
<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('announcements', function (Blueprint $table) {
            $table->id();

            $table->unsignedBigInteger('organization_id');
            $table->unsignedBigInteger('created_by_member_id');

            $table->string('title', 180);
            $table->text('content');

            $table->string('status', 20)->default('draft');
            $table->timestamp('published_at')->nullable();

            $table->timestamps();
            $table->softDeletes();

            // Indexes
            $table->index(
                ['organization_id', 'status', 'published_at'],
                'announcements_org_status_published_index'
            );

            $table->index(
                ['organization_id', 'created_by_member_id'],
                'announcements_org_creator_index'
            );

            // Organization foreign key
            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();

            // Composite foreign key:
            // Creator must belong to the same organization.
            $table->foreign(
                ['organization_id', 'created_by_member_id'],
                'announcements_creator_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('organization_members')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('announcements');
    }
};
