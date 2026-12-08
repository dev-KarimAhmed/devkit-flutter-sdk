<?php
declare(strict_types=1);

use Qriib\Wiisaal\Client;

if (!class_exists(Client::class)) {
    require_once __DIR__ . '/../wordpress/qriib-meetings/includes/Client.php';
}

function check(bool $ok): void
{
    if (!$ok) {
        throw new RuntimeException('Check failed at line ' . debug_backtrace()[0]['line']);
    }
}

$calls = [];
$transport = static function ($url, $headers, $body) use (&$calls) {
    check($headers['key'] === 'key');
    check($headers['hash-signature'] === base64_encode(hash_hmac('sha256', $body, 'secret', true)));
    $calls[] = [basename($url), json_decode($body, true, 512, JSON_THROW_ON_ERROR)];
    return match (basename($url)) {
        'create_quick_video_room' => [201, '{"data":{"room_id":"room-1"}}'],
        'join_room' => [200, '{"final_link":"https://example.test/join?token=test"}'],
        'end_room' => [204, ''],
    };
};
$client = new Client('key', 'secret', 'project', $transport);
check($client->createQuickVideoRoom('uuid', 'جلسة', 'Welcome')['data']['room_id'] === 'room-1');
check($calls[0][1] === ['project_id' => 'project', 'client_room_id' => 'uuid', 'name' => 'Host', 'max_participants' => 10, 'empty_timeout' => 300,
    'metadata' => ['room_title' => 'جلسة', 'welcome_message' => 'Welcome']]);
check(isset($client->joinRoom('room-1', 'Member')['final_link']));
check($calls[1][1] === ['room_id' => 'room-1', 'user_info' => ['name' => 'Member', 'is_admin' => false]]);
check($client->endRoom('room-1') === []);
check($calls[2][1] === ['room_id' => 'room-1']);
try {
    (new Client('key', 'secret', 'project', fn() => [403, '']))->endRoom('room-1');
    check(false);
} catch (RuntimeException $error) {
    check($error->getCode() === 403);
}
echo "Room checks passed.\n";
