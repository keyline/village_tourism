<?php

namespace Database\Seeders;

use App\Models\User;
use App\Models\Village;
use App\Models\VillagerProfile;
use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Str;
use RuntimeException;

class VillagerApprovalDemoSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        if (! app()->environment('local')) {
            throw new RuntimeException('Villager approval demo data may only be seeded locally.');
        }

        $villages = Village::query()->active()->oldest('id')->limit(3)->get();

        if ($villages->isEmpty()) {
            throw new RuntimeException('Create an active village before seeding demo registrations.');
        }

        $registrations = [
            ['name' => 'Demo Asha Das', 'address' => 'Demo address 1, Odisha', 'phone' => '0000000001', 'active' => true],
            ['name' => 'Demo Bikash Sahu', 'address' => 'Demo address 2, Odisha', 'phone' => '0000000002', 'active' => true],
            ['name' => 'Demo Charu Nayak', 'address' => 'Demo address 3, Odisha', 'phone' => '0000000003', 'active' => true],
            ['name' => 'Demo Deepak Pradhan', 'address' => 'Demo address 4, Odisha', 'phone' => '0000000004', 'active' => true],
            ['name' => 'Demo Esha Mohanty', 'address' => 'Demo address 5, Odisha', 'phone' => '0000000005', 'active' => true],
            ['name' => 'Demo Farhan Ali', 'address' => 'Demo address 6, Odisha', 'phone' => '0000000006', 'active' => false],
        ];

        DB::transaction(function () use ($registrations, $villages): void {
            foreach ($registrations as $index => $details) {
                $email = sprintf('demo.villager.%02d@example.test', $index + 1);
                $user = User::query()->firstOrNew(['email' => $email]);

                if ($user->exists && $user->role !== 'villager') {
                    throw new RuntimeException("Demo email {$email} belongs to a different role.");
                }

                if (! $user->exists) {
                    $user->name = $details['name'];
                    $user->role = 'villager';
                    $user->is_active = $details['active'];
                    $user->password = Str::random(48);
                    $user->save();
                }

                VillagerProfile::query()->firstOrCreate(['user_id' => $user->id], [
                    'village_id' => $villages[$index % $villages->count()]->id,
                    'address' => $details['address'],
                    'phone' => $details['phone'],
                ]);
            }
        });
    }
}
