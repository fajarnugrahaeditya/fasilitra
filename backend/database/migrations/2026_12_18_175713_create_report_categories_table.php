
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('report_categories', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id');

            $table->string('name', 255);

            $table->text('description')->nullable();

            $table->boolean('is_active')->default(true);

            $table->timestamps();

            // Mendukung relasi komposit ke tabel reports.
            $table->unique(
                ['organization_id', 'id'],
                'report_categories_org_id_unique'
            );

            // Nama kategori tidak boleh duplikat dalam satu organisasi.
            $table->unique(
                ['organization_id', 'name'],
                'report_categories_org_name_unique'
            );

            $table->index(
                ['organization_id', 'is_active'],
                'report_categories_org_active_index'
            );

            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('report_categories');
    }
};
