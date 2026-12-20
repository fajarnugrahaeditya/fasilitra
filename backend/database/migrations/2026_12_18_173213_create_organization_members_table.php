
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('organization_members', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id')
                ->constrained('organizations')
                ->restrictOnDelete();

            $table->foreignId('user_id')
                ->constrained('users')
                ->restrictOnDelete();

            $table->enum('role', [
                'administrator',
                'technician',
                'staff',
            ]);

            $table->boolean('is_owner')->default(false);

            $table->enum('status', [
                'active',
                'inactive',
            ])->default('active');

            $table->timestamp('joined_at')->useCurrent();

            $table->timestamps();

            // Satu user hanya boleh memiliki satu membership
            // dalam satu organisasi.
            $table->unique(
                ['organization_id', 'user_id'],
                'org_members_org_user_unique'
            );

            // Dibutuhkan sebagai target composite foreign key
            // oleh tabel-tabel operasional berikutnya.
            $table->unique(
                ['organization_id', 'id'],
                'org_members_org_id_unique'
            );

            $table->index(
                ['user_id', 'status'],
                'org_members_user_status_index'
            );

            $table->index(
                ['organization_id', 'role', 'status'],
                'org_members_role_status_index'
            );
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_members');
    }
};
