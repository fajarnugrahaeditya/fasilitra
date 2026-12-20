
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('reports', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id');

            $table->unsignedBigInteger('created_by_member_id');

            $table->unsignedBigInteger('assigned_to_member_id')->nullable();

            $table->unsignedBigInteger('reopened_by_member_id')->nullable();

            $table->unsignedBigInteger('facility_id')->nullable();

            $table->unsignedBigInteger('category_id');

            $table->unsignedBigInteger('location_id')->nullable();

            $table->string('report_number', 50);

            $table->string('title', 255);

            $table->text('description');

            $table->enum('priority', [
                'low',
                'medium',
                'high',
                'critical',
            ])->default('medium');

            $table->enum('status', [
                'pending',
                'in_progress',
                'on_hold',
                'completed',
                'reopened',
                'rejected',
            ])->default('pending');

            $table->text('rejection_reason')->nullable();

            $table->text('reopen_reason')->nullable();

            $table->unsignedInteger('reopen_count')->default(0);

            $table->timestamp('completed_at')->nullable();

            $table->timestamp('reopened_at')->nullable();

            $table->timestamps();

            // Unique laporan per organisasi.
            $table->unique(
                ['organization_id', 'report_number'],
                'reports_org_number_unique'
            );

            // Mendukung relasi komposit ke tabel lain.
            $table->unique(
                ['organization_id', 'id'],
                'reports_org_id_unique'
            );

            // Index pencarian laporan.
            $table->index(
                ['organization_id', 'status', 'created_at'],
                'reports_org_status_created_index'
            );

            $table->index(
                ['organization_id', 'assigned_to_member_id'],
                'reports_org_assigned_index'
            );

            $table->index(
                ['organization_id', 'created_by_member_id'],
                'reports_org_creator_index'
            );

            $table->index(
                ['organization_id', 'facility_id'],
                'reports_org_facility_index'
            );

            $table->index(
                ['organization_id', 'priority'],
                'reports_org_priority_index'
            );

            // Relasi organisasi.
            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();

            // Pembuat laporan harus anggota organisasi yang sama.
            $table->foreign(
                ['organization_id', 'created_by_member_id'],
                'reports_creator_member_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('organization_members')
                ->restrictOnDelete();

            // Anggota yang ditugaskan harus dari organisasi yang sama.
            $table->foreign(
                ['organization_id', 'assigned_to_member_id'],
                'reports_assigned_member_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('organization_members')
                ->restrictOnDelete();

            // Administrator yang membuka kembali laporan.
            $table->foreign(
                ['organization_id', 'reopened_by_member_id'],
                'reports_reopened_by_member_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('organization_members')
                ->restrictOnDelete();

            // Kategori laporan harus dari organisasi yang sama.
            $table->foreign(
                ['organization_id', 'category_id'],
                'reports_category_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('report_categories')
                ->restrictOnDelete();

            // Fasilitas opsional, tetapi harus dari organisasi yang sama.
            $table->foreign(
                ['organization_id', 'facility_id'],
                'reports_facility_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('facilities')
                ->restrictOnDelete();

            // Lokasi opsional, tetapi harus dari organisasi yang sama.
            $table->foreign(
                ['organization_id', 'location_id'],
                'reports_location_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('locations')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('reports');
    }
};
