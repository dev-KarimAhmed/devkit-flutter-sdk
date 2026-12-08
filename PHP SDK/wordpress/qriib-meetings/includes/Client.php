<?php
declare(strict_types=1);

namespace Qriib\Wiisaal;

use Closure;
use InvalidArgumentException;
use RuntimeException;

final class Client
{
    private Closure $transport;

    /** Transport receives (URL, headers, raw JSON) and returns [HTTP status, body]. */
    public function __construct(
        private string $apiKey,
        private string $secretKey,
        private string $projectId,
        ?callable $transport = null
    ) {
        if (trim($apiKey) === '' || preg_match('/[\r\n]/', $apiKey) || trim($secretKey) === '' || trim($projectId) === '') {
            throw new InvalidArgumentException('Valid project credentials and project ID are required.');
        }
        $this->transport = Closure::fromCallable($transport ?? [self::class, 'send']);
    }

    public function createQuickVideoRoom(
        string $clientRoomId,
        string $title,
        string $welcomeMessage,
        string $hostName = 'Host',
        int $maxParticipants = 10,
        int $emptyTimeout = 300
    ): array {
        if (trim($clientRoomId) === '' || trim($title) === '' || trim($welcomeMessage) === '' || trim($hostName) === '') {
            throw new InvalidArgumentException('Room ID, title, welcome message and host name are required.');
        }
        return $this->post('create_quick_video_room', [
            'project_id' => $this->projectId,
            'client_room_id' => $clientRoomId,
            'name' => $hostName,
            'max_participants' => $maxParticipants,
            'empty_timeout' => $emptyTimeout,
            'metadata' => ['room_title' => $title, 'welcome_message' => $welcomeMessage],
        ]);
    }

    public function joinRoom(string $roomId, string $name, bool $isAdmin = false): array
    {
        if (trim($roomId) === '' || trim($name) === '') {
            throw new InvalidArgumentException('Room ID and participant name are required.');
        }
        return $this->post('join_room', [
            'room_id' => $roomId,
            'user_info' => ['name' => $name, 'is_admin' => $isAdmin],
        ]);
    }

    public function endRoom(string $roomId): array
    {
        if (trim($roomId) === '') {
            throw new InvalidArgumentException('Room ID is required.');
        }
        return $this->post('end_room', ['room_id' => $roomId]);
    }

    private function post(string $operation, array $payload): array
    {
        $body = json_encode($payload, JSON_THROW_ON_ERROR | JSON_UNESCAPED_UNICODE | JSON_UNESCAPED_SLASHES);
        $headers = [
            'Content-Type' => 'application/json',
            'X-Qriib-SDK' => 'wiisaal-php/0.1.0',
            'key' => $this->apiKey,
            'hash-signature' => base64_encode(hash_hmac('sha256', $body, $this->secretKey, true)),
        ];
        [$status, $raw] = ($this->transport)('https://api.qriib.dev/api/v4/rooms/' . $operation, $headers, $body);
        if ($status < 200 || $status >= 300) {
            throw new RuntimeException('Qriib request failed (HTTP ' . $status . ').', $status);
        }
        if (($status === 204 || $operation === 'end_room') && $raw === '') {
            return [];
        }
        $data = json_decode($raw, true, 512, JSON_THROW_ON_ERROR);
        if (!is_array($data)) {
            throw new RuntimeException('Unexpected Qriib response.');
        }
        return $data;
    }

    private static function send(string $url, array $headers, string $body): array
    {
        $lines = [];
        foreach ($headers as $key => $value) {
            $lines[] = "$key: $value";
        }
        $context = stream_context_create(['http' => [
            'method' => 'POST', 'header' => $lines, 'content' => $body,
            'ignore_errors' => true, 'follow_location' => 0, 'timeout' => 20,
        ]]);
        $raw = @file_get_contents($url, false, $context);
        $responseHeaders = function_exists('http_get_last_response_headers')
            ? http_get_last_response_headers() : ($http_response_header ?? []);
        if ($raw === false || !preg_match('/^HTTP\/\S+\s+(\d{3})/', $responseHeaders[0] ?? '', $match)) {
            throw new RuntimeException('Could not reach the Qriib API.');
        }
        return [(int) $match[1], $raw];
    }
}
