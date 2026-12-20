<?php

namespace App\Services;

use App\Models\Organization;
use Closure;
use Illuminate\Support\Facades\DB;
use RuntimeException;

class ReportNumberService
{
    /**
     * Menjalankan callback dengan nomor laporan berikutnya.
     *
     * Pembuatan nomor dan proses dalam callback berada
     * dalam satu transaksi database.
     *
     * @template T
     * @param Closure(string): T $callback
     * @return T
     */
    public function withNextNumber(
        Organization $organization,
        Closure $callback
    ): mixed {
        return DB::transaction(function () use ($organization, $callback) {
            // Pastikan organisasi memiliki satu baris sequence.
            // Unique organization_id mencegah sequence ganda.
            DB::table('organization_report_sequences')->insertOrIgnore([
                'organization_id' => $organization->id,
                'last_number' => 0,
                'created_at' => now(),
                'updated_at' => now(),
            ]);

            // Kunci baris sequence agar proses organisasi yang sama
            // berjalan secara berurutan.
            $sequence = DB::table('organization_report_sequences')
                ->where('organization_id', $organization->id)
                ->lockForUpdate()
                ->first();

            if ($sequence === null) {
                throw new RuntimeException(
                    'Sequence nomor laporan gagal ditemukan.'
                );
            }

            $nextNumber = (int) $sequence->last_number + 1;

            // Simpan nomor terakhir yang telah digunakan.
            DB::table('organization_report_sequences')
                ->where('organization_id', $organization->id)
                ->update([
                    'last_number' => $nextNumber,
                    'updated_at' => now(),
                ]);

            $reportNumber = sprintf('RPT-%06d', $nextNumber);

            // Callback dijalankan sebelum transaksi selesai.
            // Jika callback gagal, perubahan sequence ikut rollback.
            return $callback($reportNumber);
        });
    }
}
