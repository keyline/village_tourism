<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('product_categories', function (Blueprint $table): void {
            $table->id();
            $table->string('name', 100)->unique();
            $table->string('status', 16)->default('active');
            $table->timestamp('disabled_at')->nullable();
            $table->foreignId('disabled_by')->nullable()->constrained('users')->nullOnDelete();
        });

        DB::table('product_categories')->insert([
            ['name' => 'Baskets'],
            ['name' => 'Trays'],
            ['name' => 'Wall plates'],
        ]);
        DB::table('offering_types')->updateOrInsert(['name' => 'Sabai Craft'], ['name' => 'Sabai Craft']);

        Schema::create('local_businesses', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('category_id')->constrained()->restrictOnDelete();
            $table->foreignId('offering_type_id')->constrained()->restrictOnDelete();
            $table->string('name', 150);
            $table->string('contact_person', 150);
            $table->string('contact_number', 30);
            $table->string('website', 2048)->nullable();
            $table->text('description');
            $table->string('status', 16)->default('pending');
            $table->unsignedInteger('version')->default(1);
            $table->foreignId('created_by')->constrained('users')->restrictOnDelete();
            $table->foreignId('reviewed_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('reviewed_at')->nullable();
            $table->foreignId('deactivated_by')->nullable()->constrained('users')->restrictOnDelete();
            $table->timestamp('deactivated_at')->nullable();
            $table->timestamps();
            $table->index(['status', 'id']);
        });

        Schema::create('local_business_product_category', function (Blueprint $table): void {
            $table->foreignId('local_business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('product_category_id')->constrained()->restrictOnDelete();
            $table->primary(['local_business_id', 'product_category_id']);
        });

        Schema::create('local_business_village', function (Blueprint $table): void {
            $table->foreignId('local_business_id')->constrained()->cascadeOnDelete();
            $table->foreignId('village_id')->constrained()->restrictOnDelete();
            $table->primary(['local_business_id', 'village_id']);
        });

        Schema::create('local_business_reviews', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('local_business_id')->constrained()->cascadeOnDelete();
            $table->unsignedInteger('version');
            $table->string('decision', 16);
            $table->foreignId('reviewed_by')->constrained('users')->restrictOnDelete();
            $table->timestamp('created_at');
            $table->unique(['local_business_id', 'version']);
        });

        Schema::create('local_business_photos', function (Blueprint $table): void {
            $table->id();
            $table->foreignId('local_business_id')->constrained()->cascadeOnDelete();
            $table->string('path');
            $table->string('thumbnail_path');
            $table->string('mime_type', 30);
            $table->string('description', 200)->nullable();
            $table->timestamps();
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('local_business_photos');
        Schema::dropIfExists('local_business_reviews');
        Schema::dropIfExists('local_business_village');
        Schema::dropIfExists('local_business_product_category');
        Schema::dropIfExists('local_businesses');
        Schema::dropIfExists('product_categories');
    }
};
