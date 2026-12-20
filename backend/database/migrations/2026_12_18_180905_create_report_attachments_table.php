<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('report_attachments', function (Blueprint $table) {
            $table->id();

            $table->foreignId('organization_id');
            $table->unsignedBigInteger('report_id');
            $table->unsignedBigInteger('uploaded_by_member_id');

            $table->enum('attachment_type', ['issue', 'evidence']);

            $table->string('file_path', 255);
            $table->string('original_name', 255);
            $table->string('mime_type', 100);
            $table->unsignedBigInteger('file_size');

            $table->timestamps();

            $table->index(
                ['organization_id', 'report_id'],
                'report_attachments_org_report_index'
            );

            $table->index(
                ['organization_id', 'uploaded_by_member_id'],
                'report_attachments_org_uploader_index'
            );

            $table->foreign('organization_id')
                ->references('id')
                ->on('organizations')
                ->restrictOnDelete();

            $table->foreign(
                ['organization_id', 'report_id'],
                'report_attachments_report_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('reports')
                ->restrictOnDelete();

            $table->foreign(
                ['organization_id', 'uploaded_by_member_id'],
                'report_attachments_uploader_foreign'
            )
                ->references(['organization_id', 'id'])
                ->on('organization_members')
                ->restrictOnDelete();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('report_attachments');
    }
};
