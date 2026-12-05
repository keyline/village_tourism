<?php

namespace Database\Seeders;

use App\Models\Community;
use Illuminate\Database\Seeder;

class CommunitySeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        foreach (['Mirgan weavers', 'Bhatra performers', 'local craft artisans', 'Gadaba and other local communities', 'Local communities', 'Local craft practitioners and performers', 'Local craft and performing communities', 'Local Adivasi communities', 'authorised forest guides', 'Mayurbhanj Chhau gurus, dancers, musicians and craft practitioners', 'Women-led Sabai grass producer groups'] as $name) {
            Community::query()->firstOrCreate(['name' => $name]);
        }
    }
}
