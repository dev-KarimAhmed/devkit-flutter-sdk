<?php
defined('ABSPATH') || exit;
$frame = $embed ? wp_unique_id('qriib-room-') : '';
?>
<form method="post" action="<?php echo esc_url(admin_url('admin-post.php')); ?>" <?php if ($embed) : ?>target="<?php echo esc_attr($frame); ?>"<?php endif; ?>>
    <input type="hidden" name="action" value="qriib_join">
    <input type="hidden" name="meeting" value="<?php echo (int) $id; ?>">
    <?php wp_nonce_field('qriib_join_' . $id, '_wpnonce', false); ?>
    <button type="submit">Join meeting</button>
    <?php if ($embed) : ?><button type="submit" formtarget="_blank">Open in a new tab</button><?php endif; ?>
</form>
<?php if ($embed) : ?>
<iframe name="<?php echo esc_attr($frame); ?>" title="<?php echo esc_attr(get_the_title($id)); ?>" width="100%" height="520" allow="camera; microphone; fullscreen; display-capture" referrerpolicy="no-referrer"></iframe>
<?php endif; ?>
