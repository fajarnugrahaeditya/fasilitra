
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('facilities', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id');

            $table->unsignedBigInteger('facility_category_id');

            $table->unsignedBigInteger('location_id')->nullable();

            $table->string('code', 50);

            $table->string('name', 255);

            $table->text('description')->nullable();

            $table->enum('condition', [
                'good',
                'needs_repair',
                'damaged',
            ])->default('good');

            $table->boolean('is_active')->default(true);

            $table->timestamps();

            // Mendukung relasi komposit dalam organisasi yang sama.
            $table->unique(
                ['organization_id', 'id'],
                'facilities_org_id_unique'
            );

            // Kode fasilitas harus unik per organisasi.
            $table->unique(
                ['organization_id', 'code'],
                'facilities_org_code_unique'
            );

            // Index kategori dan lokasi.
            $table->index(
                ['organization_id', 'facility_category_id'],
                'facilities_org_category_index'
            );

            $table->index(
                ['organization_id', 'location_id'],
                'facilities_org_location_index'
            );

            $table->index(
                ['organization_id', 'condition'],
                'facilities_org_condition_index'
            );

            $table->index(
                ['organization_id', 'is_active'],
                'facilities_org_active_index'
            );

            // Relasi organisasi.
            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();

            // Kategori fasilitas harus dari organisasi yang sama.
            $table->foreign(
                ['organization_id', 'facility_category_id'],
                'facilities_category_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('facility_categories')
                ->restrictOnDelete();

            // Lokasi opsional, tetapi jika diisi harus
            // berasal dari organisasi yang sama.
            $table->foreign(
                ['organization_id', 'location_id'],
                'facilities_location_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('locations')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('facilities');
    }
};
