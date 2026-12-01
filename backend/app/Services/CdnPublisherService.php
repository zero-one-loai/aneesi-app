<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

/**
 * Generates static CDN-ready JSON manifests so mobile clients fetch updates
 * from Cloudflare R2 / jsDelivr globally without hitting PHP directly.
 */
class CdnPublisherService
{
    public function buildManifestPayload(): array
    {
        $reciters = DB::table('reciters')
            ->where('is_active', true)
            ->orderBy('sort_order')
            ->get(['slug', 'name_ar', 'name_en', 'audio_codec', 'bitrate_kbps', 'total_size_mb', 'cdn_base_url', 'sha256'])
            ->toArray();

        $config = DB::table('app_configs')
            ->pluck('value', 'key')
            ->toArray();

        return [
            'schema_version' => 1,
            'app_name' => 'Aneesi',
            'developer' => 'Zero_One Company',
            'updated_at' => now()->toIso8601String(),
            'min_supported_version' => $config['min_supported_version'] ?? '1.0.0',
            'latest_version' => $config['latest_version'] ?? '1.0.0',
            'reciters' => $reciters,
        ];
    }

    public function publishManifest(): array
    {
        $payload = $this->buildManifestPayload();
        $json = json_encode($payload, JSON_UNESCAPED_UNICODE | JSON_PRETTY_PRINT);

        // Target CDN upload endpoint (e.g. Cloudflare R2 S3-compatible or GitHub Contents API)
        $targetUrl = config('services.cdn.manifest_upload_url');
        $token = config('services.cdn.api_token');

        if (empty($targetUrl) || empty($token)) {
            $localPath = storage_path('app/public/manifest.json');
            @mkdir(dirname($localPath), 0755, true);
            file_put_contents($localPath, $json);
            return [
                'status' => 'exported_locally',
                'path' => $localPath,
                'bytes' => strlen($json),
            ];
        }

        $response = Http::withToken($token)
            ->timeout(20)
            ->withBody($json, 'application/json')
            ->put($targetUrl);

        return [
            'status' => $response->successful() ? 'published' : 'failed',
            'http_code' => $response->status(),
        ];
    }
}
