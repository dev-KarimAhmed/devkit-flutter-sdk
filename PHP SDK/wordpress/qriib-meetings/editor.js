(function (wp) {
    const el = wp.element.createElement;
    wp.blocks.registerBlockType('qriib/meeting', {
        apiVersion: 3,
        title: 'Qriib Meeting',
        category: 'embed',
        icon: 'video-alt2',
        attributes: {
            id: { type: 'integer', default: 0 },
            embed: { type: 'boolean', default: false }
        },
        edit: function ({ attributes, setAttributes }) {
            return el('div', wp.blockEditor.useBlockProps(),
                el(wp.components.TextControl, {
                    label: 'Qriib meeting ID',
                    help: 'Use the WordPress ID shown under Qriib Meetings.',
                    type: 'number', min: 1, value: attributes.id || '',
                    onChange: value => setAttributes({ id: Math.max(0, parseInt(value, 10) || 0) })
                }),
                el(wp.components.ToggleControl, {
                    label: 'Open the meeting inside this page',
                    checked: attributes.embed,
                    onChange: embed => setAttributes({ embed })
                })
            );
        },
        save: function () { return null; }
    });
})(window.wp);
