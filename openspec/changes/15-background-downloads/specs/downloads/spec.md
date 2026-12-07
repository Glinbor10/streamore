# Downloads in the background

Scenario: leave the app while downloading
- Given a download is running on Android
- When the user leaves the app or locks the screen
- Then the download keeps going
- And a notification shows the title and the percentage

Scenario: cancel from the notification
- Given a download shows its notification
- When the user taps "Cancelar"
- Then the download stops and its partial file is deleted
- And the notification goes away when the queue is empty

Scenario: queue ends
- Given several downloads are queued
- When the last one finishes or fails
- Then the service stops

Scenario: notifications refused
- Given the user refused the notification permission
- When a download starts
- Then it runs as before without a notification

Scenario: sign out
- Given a download is running
- When the user signs out
- Then the download is cancelled and the service stops
