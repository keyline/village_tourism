<?php

namespace App\Services;

use DOMDocument;
use DOMNode;
use DOMText;

class ListingDescription
{
    public const SHORT_MAX_LENGTH = 180;

    private const ALLOWED_TAGS = ['p', 'br', 'strong', 'b', 'em', 'i', 'h2', 'h3', 'ul', 'ol', 'li', 'blockquote', 'a'];

    private const BLOCKED_TAGS = ['script', 'style', 'iframe', 'object', 'embed', 'svg', 'math', 'form', 'template'];

    public function sanitize(string $description): string
    {
        $description = trim($description);
        if ($description === '') {
            return '';
        }
        if (! str_contains($description, '<')) {
            return '<p>'.nl2br(e($description)).'</p>';
        }

        $document = new DOMDocument('1.0', 'UTF-8');
        $previous = libxml_use_internal_errors(true);
        try {
            $document->loadHTML('<!DOCTYPE html><html><head><meta charset="UTF-8"></head><body>'.$description.'</body></html>', LIBXML_NONET | LIBXML_NOERROR | LIBXML_NOWARNING);
        } finally {
            libxml_clear_errors();
            libxml_use_internal_errors($previous);
        }

        $html = '';
        foreach ($document->getElementsByTagName('body')->item(0)?->childNodes ?? [] as $node) {
            $html .= $this->sanitizeNode($node);
        }

        return $html;
    }

    public function plainText(?string $description): string
    {
        if ($description === null || ! str_contains($description, '<')) {
            return trim($description ?? '');
        }

        $html = $this->sanitize($description ?? '');
        $html = preg_replace('~</(?:p|h2|h3|li|blockquote)>|<br\s*/?>(?:\r?\n)?~i', "\n", $html);

        return trim(html_entity_decode(strip_tags($html), ENT_QUOTES | ENT_HTML5, 'UTF-8'));
    }

    private function sanitizeNode(DOMNode $node): string
    {
        if ($node instanceof DOMText) {
            return e($node->nodeValue);
        }
        if ($node->nodeType !== XML_ELEMENT_NODE) {
            return '';
        }

        $tag = strtolower($node->nodeName);
        if (in_array($tag, self::BLOCKED_TAGS, true)) {
            return '';
        }

        $children = '';
        foreach ($node->childNodes as $child) {
            $children .= $this->sanitizeNode($child);
        }
        if (! in_array($tag, self::ALLOWED_TAGS, true)) {
            return $children;
        }
        if ($tag === 'br') {
            return '<br>';
        }
        if ($tag === 'a') {
            $href = trim($node->attributes?->getNamedItem('href')?->nodeValue ?? '');
            if (! filter_var($href, FILTER_VALIDATE_URL) || ! preg_match('/^https?:\/\//i', $href)) {
                return $children;
            }

            return '<a href="'.e($href).'" rel="nofollow noopener noreferrer">'.$children.'</a>';
        }

        return '<'.$tag.'>'.$children.'</'.$tag.'>';
    }
}
