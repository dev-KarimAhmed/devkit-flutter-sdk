<?php
/**
 * Plugin Name: Qriib Meetings
 * Description: Create video rooms and let site members join using a shortcode.
 * Version: 0.2.0
 * Requires PHP: 8.0
 */
namespace Qriib\WordPress;

use Qriib\Wiisaal\Client;
use RuntimeException;

defined('ABSPATH') || exit;
if (!class_exists(Client::class)) {
    require_once __DIR__ . '/includes/Client.php';
}

add_action('init', static function () {
    register_post_type('qriib_meeting', ['public' => false, 'show_ui' => false]);
});

function client(): Client
{
    return new Client(
        get_option('qriib_api_key', ''),
        get_option('qriib_secret_key', ''),
        get_option('qriib_project_id', ''),
        static function ($url, $headers, $body) {
            $result = wp_remote_post($url, [
                'headers' => $headers, 'body' => $body, 'timeout' => 20, 'redirection' => 0,
            ]);
            if (is_wp_error($result)) {
                throw new RuntimeException('Could not reach Qriib.');
            }
            return [wp_remote_retrieve_response_code($result), wp_remote_retrieve_body($result)];
        }
    );
}

function admin_request(string $action): void
{
    if (!current_user_can('manage_options')) {
        wp_die('Administrator access required.', '', ['response' => 403]);
    }
    check_admin_referer($action);
}

function admin_return(): void
{
    wp_safe_redirect(admin_url('admin.php?page=qriib-meetings'), 303);
    exit;
}

add_action('admin_post_qriib_configure', static function () {
    admin_request('qriib_configure');
    foreach (['project_id', 'api_key', 'secret_key'] as $key) {
        $value = $_POST[$key] ?? '';
        if (is_string($value) && trim($value) !== '') {
            update_option('qriib_' . $key, trim(wp_unslash($value)), false);
        }
    }
    admin_return();
});

add_action('admin_menu', static function () {
    add_menu_page('Qriib Meetings', 'Qriib Meetings', 'manage_options', 'qriib-meetings', __NAMESPACE__ . '\\admin_page');
});

function admin_page(): void
{
    ?>
    <div class="wrap"><h1>Qriib Meetings</h1>
    <h2>Project connection</h2>
    <form method="post" action="<?php echo esc_url(admin_url('admin-post.php')); ?>">
        <input type="hidden" name="action" value="qriib_configure">
        <?php wp_nonce_field('qriib_configure'); ?>
        <p><label>Project ID <input name="project_id" value="<?php echo esc_attr(get_option('qriib_project_id', '')); ?>"></label></p>
        <p><label>API key <input type="password" name="api_key" autocomplete="new-password"></label></p>
        <p><label>Secret key <input type="password" name="secret_key" autocomplete="new-password"></label></p>
        <p>Leave key fields empty to keep the saved values.</p>
        <?php submit_button('Save connection'); ?>
    </form>
    <h2>Create a video meeting</h2>
    <form method="post" action="<?php echo esc_url(admin_url('admin-post.php')); ?>">
        <input type="hidden" name="action" value="qriib_create">
        <?php wp_nonce_field('qriib_create'); ?>
        <label>Meeting title <input name="title" required></label>
        <?php submit_button('Create meeting'); ?>
    </form>
    <h2>Meeting shortcodes</h2>
    <p>Any signed-in site member can join these meetings.</p><ul>
    <?php foreach (get_posts(['post_type' => 'qriib_meeting', 'post_status' => 'private', 'numberposts' => -1]) as $meeting) : ?>
        <li><?php echo esc_html($meeting->post_title); ?> <code>[qriib_meeting id="<?php echo (int) $meeting->ID; ?>"]</code></li>
    <?php endforeach; ?>
    </ul></div>
    <?php
}

// For trusted server-side callers. Authorize the triggering action before calling.
function create_meeting(string $title, string $hostName): int|\WP_Error
{
    try {
        $result = client()->createQuickVideoRoom(wp_generate_uuid4(), $title, 'Welcome to ' . $title, $hostName);
        $data = $result['data'] ?? $result;
        $room = $data['room_id'] ?? '';
        if (!is_string($room) || trim($room) === '') {
            throw new RuntimeException('Missing room ID.');
        }
    } catch (\Exception $error) {
        return new \WP_Error('qriib_create', 'Could not create the meeting. Check the project connection and Qriib room list before retrying.');
    }
    $post = wp_insert_post(wp_slash([
        'post_type' => 'qriib_meeting', 'post_title' => $title, 'post_status' => 'private',
        'meta_input' => ['_qriib_room' => $room],
    ]), true);
    if (is_wp_error($post) || get_post_meta($post, '_qriib_room', true) !== $room) {
        return new \WP_Error('qriib_save', 'Room created on Qriib, but WordPress could not save it.', ['room_id' => $room]);
    }
    do_action('qriib_meeting_created', $post, $room);
    return $post;
}

add_action('admin_post_qriib_create', static function () {
    admin_request('qriib_create');
    $title = sanitize_text_field(wp_unslash($_POST['title'] ?? ''));
    $result = create_meeting($title, wp_get_current_user()->display_name);
    if (is_wp_error($result)) {
        wp_die(esc_html($result->get_error_message()));
    }
    admin_return();
});

function can_join(int $id): bool
{
    return is_user_logged_in() && is_user_member_of_blog()
        && get_post_type($id) === 'qriib_meeting' && get_post_status($id) === 'private'
        && apply_filters('qriib_meeting_can_join', true, $id, get_current_user_id());
}

function render_meeting(int $id, bool $embed = false): string
{
    if (!is_user_logged_in()) {
        return '<a href="' . esc_url(wp_login_url(get_permalink())) . '">Sign in to join the meeting</a>';
    }
    if (!$id || !can_join($id)) {
        return '';
    }
    $template = locate_template('qriib-meetings/meeting.php') ?: __DIR__ . '/templates/meeting.php';
    ob_start();
    include $template;
    return (string) ob_get_clean();
}

add_shortcode('qriib_meeting', static function ($attributes) {
    return render_meeting(absint($attributes['id'] ?? 0), ($attributes['embed'] ?? '') === 'yes');
});

add_action('init', static function () {
    wp_register_script('qriib-meeting-editor', plugins_url('editor.js', __FILE__),
        ['wp-blocks', 'wp-block-editor', 'wp-element', 'wp-components'], '0.2.0', true);
    register_block_type('qriib/meeting', [
        'api_version' => 3,
        'editor_script' => 'qriib-meeting-editor',
        'attributes' => [
            'id' => ['type' => 'integer', 'default' => 0],
            'embed' => ['type' => 'boolean', 'default' => false],
        ],
        'render_callback' => static fn($attrs) => render_meeting(absint($attrs['id'] ?? 0), !empty($attrs['embed'])),
    ]);
});

add_action('admin_post_qriib_join', static function () {
    $id = absint($_POST['meeting'] ?? 0);
    if (!$id || !can_join($id)) {
        wp_die('Meeting unavailable.', '', ['response' => 403]);
    }
    check_admin_referer('qriib_join_' . $id);
    try {
        $user = wp_get_current_user();
        $result = client()->joinRoom(get_post_meta($id, '_qriib_room', true), $user->display_name, current_user_can('manage_options'));
        $data = $result['data'] ?? $result;
        $link = $data['final_link'] ?? '';
        if (!is_string($link) || !filter_var($link, FILTER_VALIDATE_URL) || wp_parse_url($link, PHP_URL_SCHEME) !== 'https') {
            throw new RuntimeException('Missing meeting URL.');
        }
    } catch (\Exception $error) {
        wp_die('Could not join the meeting. Contact the site administrator.');
    }
    nocache_headers();
    wp_redirect($link, 303);
    exit;
});
