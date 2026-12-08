# Qriib PHP SDK and WordPress plugin

## WordPress

Upload `qriib-meetings.zip` through **Plugins → Add Plugin → Upload Plugin** and activate it on a site running PHP 8.0 or newer. The ZIP includes the SDK.

1. Open **Qriib Meetings** in the dashboard. Save the project ID, project API key and secret from your Qriib project.
2. Enter a title and click **Create meeting**. Copy the shortcode next to that meeting into a page or post.
3. Visit the page as a signed-in site member and click **Join meeting**. WordPress requests a fresh participant link and redirects the browser to it. Site administrators join with administrator privileges. All other site members join as participants.

The shortcode ID identifies the local meeting record. Every signed-in member of the site is eligible to join each registered room, including by its ID. Project credentials are stored in the site's options database. Treat database backups as secrets.

## Standalone PHP

Requires PHP 8.0+. The default HTTP transport uses PHP's HTTPS stream wrapper with OpenSSL and `allow_url_fopen` enabled. From a PHP application, register this local Composer package and install it using its absolute folder path.

```sh
composer config repositories.qriib path "/absolute/path/to/PHP SDK"
composer require 'qriib/wiisaal:@dev'
```

```php
require 'vendor/autoload.php';

$client = new Qriib\Wiisaal\Client(
    getenv('QRIIB_API_KEY'), getenv('QRIIB_SECRET_KEY'), getenv('QRIIB_PROJECT_ID')
);
$created = $client->createQuickVideoRoom(bin2hex(random_bytes(16)), 'Support call', 'Welcome');
$roomId = ($created['data'] ?? $created)['room_id'];
$joined = $client->joinRoom($roomId, 'Participant');
$finalLink = ($joined['data'] ?? $joined)['final_link'];
// Return the link only to this authorized participant.
// When the meeting has finished:
$client->endRoom($roomId);
```

Quick rooms default to 10 participants and a 300-second empty-room timeout. Pass the host name, participant limit and timeout as the fourth through sixth arguments to `createQuickVideoRoom` to override the defaults.

The methods return decoded API responses. HTTP failures throw a RuntimeException with the HTTP status as its code. A custom transport can be supplied as the fourth constructor argument.

## Development

Run `php tests/rooms.php` from this directory. To rebuild the uploadable plugin after editing its source, run `(cd wordpress && zip -qr ../qriib-meetings.zip qriib-meetings)`.

## WordPress development

From a trusted booking or course plugin, call the following after the booking is confirmed and authorized. Store the returned WordPress meeting ID on that booking and reuse it on subsequent requests.

```php
$meeting_id = \Qriib\WordPress\create_meeting('Consultation', 'Clinic host');
if (is_wp_error($meeting_id)) {
    return $meeting_id;
}
update_post_meta($booking_id, '_meeting_id', $meeting_id);
```

Render a saved meeting in a theme with `echo \Qriib\WordPress\render_meeting($meeting_id);`. Editors can insert the **Qriib Meeting** block and enter the same ID. Shortcode widgets accept `[qriib_meeting id="123"]`. For in-page display, enable the block's embed option or use `[qriib_meeting id="123" embed="yes"]`. The frame loads a participant URL only after the user clicks Join. In-page audio and video require HTTPS, browser permissions, and a Qriib meeting host that permits framing by your site. The embed includes a new-tab button.

To customize markup, copy `templates/meeting.php` from the plugin into `qriib-meetings/meeting.php` in your theme. Preserve the join form's action, meeting ID and nonce.

The action `qriib_meeting_created` supplies the local meeting ID and the remote room ID. The filter `qriib_meeting_can_join` receives the current decision, the local meeting ID and the WordPress user ID. Use it to restrict a booking to its participants. Both rendering and issuing the participant URL enforce the filter. With the default settings all signed-in site members can join.
