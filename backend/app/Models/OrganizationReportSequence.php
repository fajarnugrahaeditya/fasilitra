<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsTo;

class OrganizationReportSequence extends Model
{
    protected $table = 'organization_report_sequences';

    public function organization(): BelongsTo
    {
        return $this->belongsTo(Organization::class);
    }
}
