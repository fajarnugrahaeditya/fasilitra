<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('report_activities', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id');
            $table->unsignedBigInteger('report_id');
            $table->unsignedBigInteger('actor_member_id')->nullable();

            $table->string('activity_type', 100);

            $table->text('old_value')->nullable();
            $table->text('new_value')->nullable();
            $table->text('note')->nullable();

            // Riwayat hanya mencatat waktu dibuat, tanpa updated_at.
            $table->timestamp('created_at')->useCurrent();

            $table->index(
                ['organization_id', 'report_id', 'created_at'],
                'report_activities_org_report_created_index'
            );

            $table->index(
                ['organization_id', 'actor_member_id'],
                'report_activities_org_actor_index'
            );

            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();

            $table->foreign(
                ['organization_id', 'report_id'],
                'report_activities_report_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('reports')
                ->restrictOnDelete();

            $table->foreign(
                ['organization_id', 'actor_member_id'],
                'report_activities_actor_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('organization_members')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('report_activities');
    }
};
