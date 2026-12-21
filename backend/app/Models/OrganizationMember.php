<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;


#[Fillable([
    'organization_id',
    'user_id',
    'role',
    'is_owner',
    'status',
    'joined_at',
])]

class OrganizationMember extends Model
{
    public function organization(): BelongsTo
    {
        return $this->belongsTo(Organization::class);
    }

    public function user(): BelongsTo
    {
        return $this->belongsTo(User::class);
    }

    public function createdInvitations(): HasMany
    {
        return $this->hasMany(
            OrganizationInvitation::class,
            'created_by_member_id'
        );
    }

    public function createdReports(): HasMany
    {
        return $this->hasMany(
            Report::class,
            'created_by_member_id'
        );
    }

    public function assignedReports(): HasMany
    {
        return $this->hasMany(
            Report::class,
            'assigned_to_member_id'
        );
    }

    public function reopenedReports(): HasMany
    {
        return $this->hasMany(
            Report::class,
            'reopened_by_member_id'
        );
    }

    public function uploadedAttachments(): HasMany
    {
        return $this->hasMany(
            ReportAttachment::class,
            'uploaded_by_member_id'
        );
    }

    public function reportActivities(): HasMany
    {
        return $this->hasMany(
            ReportActivity::class,
            'actor_member_id'
        );
    }

    public function organizationActivities(): HasMany
    {
        return $this->hasMany(
            OrganizationActivity::class,
            'actor_member_id'
        );
    }

    protected function casts(): array
    {
        return [
            'is_owner' => 'boolean',
            'joined_at' => 'datetime',
        ];
    }
}
