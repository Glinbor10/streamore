# Player gestures

Scenario: swipe on the right half changes the system volume
- Given a video is playing on a phone with the controls hidden
- When the user swipes vertically on the right half of the screen
- Then the system volume changes and a vertical bar with a speaker icon shows the level
- And no controls or dark overlay cover the video

Scenario: swipe on the left half changes the app brightness
- Given a video is playing on a phone with the controls hidden
- When the user swipes vertically on the left half of the screen
- Then the brightness of the app changes and a vertical bar with a brightness icon shows the level

Scenario: gestures are ignored while the controls are visible
- Given the controls are visible
- When the user swipes vertically
- Then nothing changes until the controls hide

Scenario: leaving the player restores the brightness
- Given the brightness was changed with a gesture
- When the player closes
- Then the brightness returns to the system value
