<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

#[Fillable([
    'organization_id',
    'report_id',
    'uploaded_by_member_id',
    'attachment_type',
    'file_path',
    'original_name',
    'mime_type',
    'file_size',
])]
class ReportAttachment extends Model
{
    public function organization(): BelongsTo
    {
        return $this->belongsTo(Organization::class);
    }

    public function report(): BelongsTo
    {
        return $this->belongsTo(Report::class);
    }

    public function uploader(): BelongsTo
    {
        return $this->belongsTo(
            OrganizationMember::class,
            'uploaded_by_member_id'
        );
    }

    protected function casts(): array
    {
        return [
            'file_size' => 'integer',
        ];
    }
}
