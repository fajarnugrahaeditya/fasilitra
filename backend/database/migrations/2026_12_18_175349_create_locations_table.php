
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('locations', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id');

            $table->unsignedBigInteger('parent_id')->nullable();

            $table->string('name', 255);

            $table->text('description')->nullable();

            $table->boolean('is_active')->default(true);

            $table->timestamps();

            // Mendukung relasi komposit dalam organisasi yang sama.
            $table->unique(
                ['organization_id', 'id'],
                'locations_org_id_unique'
            );

            // Mencegah nama lokasi duplikat dalam satu organisasi
            // pada level parent yang sama belum dijamin oleh constraint ini.
            $table->index(
                ['organization_id', 'parent_id'],
                'locations_org_parent_index'
            );

            $table->index(
                ['organization_id', 'is_active'],
                'locations_org_active_index'
            );

            // Relasi ke organisasi.
            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();

            // Relasi hierarki: parent harus dari organisasi yang sama.
            $table->foreign(
                ['organization_id', 'parent_id'],
                'locations_parent_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('locations')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('locations');
    }
};
