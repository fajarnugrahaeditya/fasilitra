<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;

#[Fillable([
    'category_id',
    'facility_id',
    'location_id',
    'title',
    'description',
    'priority',
])]
class Report extends Model
{
    public function organization(): BelongsTo
    {
        return $this->belongsTo(Organization::class);
    }

    public function creator(): BelongsTo
    {
        return $this->belongsTo(
            OrganizationMember::class,
            'created_by_member_id'
        );
    }

    public function assignedTo(): BelongsTo
    {
        return $this->belongsTo(
            OrganizationMember::class,
            'assigned_to_member_id'
        );
    }

    public function reopenedBy(): BelongsTo
    {
        return $this->belongsTo(
            OrganizationMember::class,
            'reopened_by_member_id'
        );
    }

    public function facility(): BelongsTo
    {
        return $this->belongsTo(Facility::class);
    }

    public function category(): BelongsTo
    {
        return $this->belongsTo(
            ReportCategory::class,
            'category_id'
        );
    }

    public function location(): BelongsTo
    {
        return $this->belongsTo(Location::class);
    }

    public function attachments(): HasMany
    {
        return $this->hasMany(ReportAttachment::class);
    }

    public function activities(): HasMany
    {
        return $this->hasMany(ReportActivity::class);
    }

    protected function casts(): array
    {
        return [
            'reopen_count' => 'integer',
            'completed_at' => 'datetime',
            'reopened_at' => 'datetime',
        ];
    }
}
