<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('organization_invitations', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id');

            $table->unsignedBigInteger('created_by_member_id');

            $table->string('code_hash', 64);

            $table->enum('role', [
                'technician',
                'staff',
            ]);

            $table->unsignedInteger('max_uses')->default(1);
            $table->unsignedInteger('used_count')->default(0);

            $table->timestamp('expires_at');
            $table->timestamp('revoked_at')->nullable();

            $table->timestamps();

            // Kode undangan harus unik.
            $table->unique('code_hash');

            // Mendukung relasi komposit ke membership
            // dalam organisasi yang sama.
            $table->foreign(
                ['organization_id', 'created_by_member_id'],
                'org_invitations_creator_member_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('organization_members')
                ->restrictOnDelete();

            // Index untuk pencarian undangan per organisasi.
            $table->index(
                ['organization_id', 'role'],
                'org_invitations_org_role_index'
            );

            $table->index(
                ['organization_id', 'expires_at'],
                'org_invitations_org_expiry_index'
            );
        });
        // CHECK constraint diterapkan pada MySQL.
        // SQLite tidak mendukung ALTER TABLE ADD CONSTRAINT.
        if (DB::getDriverName() === 'mysql') {
            DB::statement("
                ALTER TABLE organization_invitations
                ADD CONSTRAINT org_invitations_usage_check
                CHECK (
                    max_uses >= 1
                    AND used_count <= max_uses
                )
            ");
        }
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_invitations');
    }
};
