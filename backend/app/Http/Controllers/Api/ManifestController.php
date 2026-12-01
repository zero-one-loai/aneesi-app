<?php

namespace App\Http\Controllers\Api;

use App\Services\CdnPublisherService;
use Illuminate\Http\JsonResponse;
use Illuminate\Routing\Controller;

class ManifestController extends Controller
{
    public function __construct(
        private readonly CdnPublisherService $publisher
    ) {}

    public function index(): JsonResponse
    {
        return response()->json($this->publisher->buildManifestPayload());
    }

    public function publishToCdn(): JsonResponse
    {
        $result = $this->publisher->publishManifest();
        return response()->json($result);
    }
}
