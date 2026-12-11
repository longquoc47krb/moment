import 'package:flutter/material.dart';

/// Fluent UI Emoji (3D style, MIT — https://github.com/microsoft/fluentui-emoji),
/// used only for the symbols of events, countdowns and reminders. Every other
/// icon in the app is a Material icon.
enum Emoji {
  tearOffCalendar('tear_off_calendar'),
  birthdayCake('birthday_cake'),
  airplaneDeparture('airplane_departure'),
  redHeart('red_heart'),
  partyPopper('party_popper'),
  graduationCap('graduation_cap'),
  briefcase('briefcase'),
  house('house'),
  runningShoe('running_shoe'),
  star('star'),
  wrappedGift('wrapped_gift'),
  beachWithUmbrella('beach_with_umbrella'),
  teddyBear('teddy_bear'),
  pawPrints('paw_prints'),
  forkAndKnife('fork_and_knife_with_plate'),
  rocket('rocket'),
  hourglass('hourglass_not_done'),
  bell('bell'),
  candle('candle'),
  flag('triangular_flag'),
  repeatButton('repeat_button');

  const Emoji(this.file);
  final String file;
  String get asset => 'assets/emoji/$file.png';
}

/// Emoji available for countdown events (stored by index).
const countdownEmojis = <Emoji>[
  Emoji.tearOffCalendar,
  Emoji.birthdayCake,
  Emoji.airplaneDeparture,
  Emoji.redHeart,
  Emoji.partyPopper,
  Emoji.graduationCap,
  Emoji.briefcase,
  Emoji.house,
  Emoji.runningShoe,
  Emoji.star,
  Emoji.wrappedGift,
  Emoji.beachWithUmbrella,
  Emoji.teddyBear,
  Emoji.pawPrints,
  Emoji.forkAndKnife,
  Emoji.rocket,
];

Emoji emojiAt(int index) =>
    countdownEmojis[index.clamp(0, countdownEmojis.length - 1)];

/// A Fluent emoji sized like an icon. [dim] fades it (inactive states).
class EmojiIcon extends StatelessWidget {
  const EmojiIcon(this.emoji, {super.key, this.size = 24, this.dim = false});

  final Emoji emoji;
  final double size;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: dim ? 0.55 : 1,
      child: Image.asset(
        emoji.asset,
        width: size,
        height: size,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
        gaplessPlayback: true,
      ),
    );
  }
}
