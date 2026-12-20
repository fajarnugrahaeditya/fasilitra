<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('organization_report_sequences', function (Blueprint $table) {
            $table->id();

            $table->unsignedBigInteger('organization_id');

            $table->unsignedBigInteger('last_number')->default(0);

            $table->timestamps();

            // One sequence per organization.
            $table->unique(
                'organization_id',
                'org_report_sequences_org_unique'
            );

            // Organization foreign key.
            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('organization_report_sequences');
    }
};
