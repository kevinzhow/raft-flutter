import 'close_surface.dart';

const _popup = {Affordance.esc, Affordance.scrim, Affordance.systemBack};
const _confirm = {Affordance.x, Affordance.esc, Affordance.systemBack};

/// The two surfaces the conversion strip above the timeline opens.
const channelConversionSurfaces = <CloseSurface>[
  CloseSurface(
    'channel-conversion-steps',
    kind: SurfaceKind.popup,
    web: 'components/channel/ChannelConversionStrip.tsx:153-191 Popover (Base UI): Escape and outside press',
    phone: _popup,
    fold: _popup,
    desktop: _popup,
    files: ['lib/features/channel_conversion_strip.dart'],
  ),
  CloseSurface(
    'channel-conversion-cancel-confirm',
    kind: SurfaceKind.dialog,
    web: 'components/channel/ChannelConversionStrip.tsx:195-208 ConfirmDialog: X and Escape, no outside press',
    webOutside: WebOutside.stays,
    phone: _confirm,
    fold: _confirm,
    desktop: _confirm,
    files: ['lib/features/channel_conversion_strip.dart'],
  ),
];
