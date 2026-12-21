<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;
use Illuminate\Database\Eloquent\Relations\HasMany;
use Illuminate\Database\Eloquent\Relations\HasOne;


#[Fillable([
    'created_by',
    'name',
    'slug',
    'type',
    'description',
    'logo_path',
    'is_active',
])]

class Organization extends Model
{
    public function creator(): BelongsTo
    {
        return $this->belongsTo(User::class, 'created_by');
    }

    public function members(): HasMany
    {
        return $this->hasMany(OrganizationMember::class);
    }

    public function ownerMember(): HasOne
    {
        return $this->hasOne(OrganizationMember::class)
            ->where('is_owner', true);
    }

    public function invitations(): HasMany
    {
        return $this->hasMany(OrganizationInvitation::class);
    }

    public function locations(): HasMany
    {
        return $this->hasMany(Location::class);
    }

    public function reportCategories(): HasMany
    {
        return $this->hasMany(ReportCategory::class);
    }

    public function facilityCategories(): HasMany
    {
        return $this->hasMany(FacilityCategory::class);
    }

    public function facilities(): HasMany
    {
        return $this->hasMany(Facility::class);
    }

    public function reports(): HasMany
    {
        return $this->hasMany(Report::class);
    }

    public function reportSequence(): HasOne
    {
        return $this->hasOne(OrganizationReportSequence::class);
    }

    public function activities(): HasMany
    {
        return $this->hasMany(OrganizationActivity::class);
    }

    protected function casts(): array
    {
        return [
            'is_active' => 'boolean',
        ];
    }
}
