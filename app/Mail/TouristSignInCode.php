<?php

namespace App\Mail;

use Illuminate\Mail\Mailable;
use Illuminate\Mail\Mailables\Content;
use Illuminate\Mail\Mailables\Envelope;

class TouristSignInCode extends Mailable
{
    public function __construct(public string $code) {}

    public function envelope(): Envelope
    {
        return new Envelope(subject: 'Your SETU sign-in code');
    }

    public function content(): Content
    {
        return new Content(
            view: 'mail.tourist-sign-in-code',
            text: 'mail.tourist-sign-in-code-text',
        );
    }
}
