<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Collection;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::table('categories', function (Blueprint $table): void {
            $table->json('listing_types')->nullable();
        });
        $defaults = [
            'dance' => ['event', 'service'],
            'music' => ['event', 'service'],
            'handicrafts' => ['event', 'product'],
            'food' => ['event', 'product', 'service'],
            'homestay' => ['accommodation'],
            'guiding' => ['service'],
        ];
        $allTypes = ['event', 'product', 'service', 'accommodation'];
        DB::table('categories')->orderBy('id')->chunkById(100, function (Collection $categories) use ($defaults, $allTypes): void {
            $existing = DB::table('listings')->whereIn('category_id', $categories->pluck('id'))
                ->select('category_id', 'type')->distinct()->get()->groupBy('category_id');
            foreach ($categories as $category) {
                $types = $defaults[strtolower(trim($category->name))] ?? $allTypes;
                $usedTypes = $existing->get($category->id, collect())->pluck('type');
                foreach ($allTypes as $type) {
                    if ($usedTypes->contains($type) && ! in_array($type, $types, true)) {
                        $types[] = $type;
                    }
                }
                DB::table('categories')->where('id', $category->id)->update([
                    'listing_types' => json_encode($types, JSON_THROW_ON_ERROR),
                ]);
            }
        });
    }

    public function down(): void
    {
        Schema::table('categories', function (Blueprint $table): void {
            $table->dropColumn('listing_types');
        });
    }
};
