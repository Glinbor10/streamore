# Episode card layout

Scenario: intrinsic sizing is removed
- Given an `EpisodeCard` with number, title, duration, plot and watched toggle
- When the card is built
- Then its body is 127 px high, driven by the text column, and no `IntrinsicHeight` widget is present

Scenario: visual output is preserved
- Given the generated screenshot suite
- When screenshots are regenerated after the layout change
- Then every screenshot is byte-identical to the baseline

Scenario: spoiler treatment is unchanged
- Given an unwatched episode
- When the card renders
- Then the thumbnail stays blurred and the hidden-plot text stays identical
