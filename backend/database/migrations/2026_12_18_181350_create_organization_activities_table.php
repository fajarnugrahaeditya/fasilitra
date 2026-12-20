<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
   public function up(): void
{
    Schema::create('organization_activities', function (Blueprint $table) {
        $table->id();

        $table->foreignId('organization_id');
        $table->unsignedBigInteger('actor_member_id')->nullable();

        $table->string('activity_type', 100);

        $table->string('target_type', 100)->nullable();
        $table->unsignedBigInteger('target_id')->nullable();

        $table->json('old_value')->nullable();
        $table->json('new_value')->nullable();

        $table->text('note')->nullable();

        $table->timestamp('created_at')->useCurrent();

        $table->index(
            ['organization_id', 'created_at'],
            'org_activities_org_created_index'
        );

        $table->index(
            ['organization_id', 'actor_member_id'],
            'org_activities_org_actor_index'
        );

        $table->index(
            ['organization_id', 'target_type', 'target_id'],
            'org_activities_org_target_index'
        );

        $table->foreign('organization_id')
            ->references('id')
            ->on('organizations')
            ->restrictOnDelete();

        $table->foreign(
            ['organization_id', 'actor_member_id'],
            'org_activities_actor_foreign'
        )
            ->references(['organization_id', 'id'])
            ->on('organization_members')
            ->restrictOnDelete();
    });
}

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('organization_activities');
    }
};
