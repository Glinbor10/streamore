# Downloads

Scenario: download a movie
- Given a movie is not downloaded
- When the user taps "Descargar"
- Then the item appears in "Descargas" with its progress
- And when it ends it shows as downloaded and plays from the local file

Scenario: where the downloads live
- Given the user opens Mi lista
- Then "Descargas" is a folder after Películas and Series, with its own icon and no menu
- And opening it lists the downloads, with a back arrow to Mi lista

Scenario: covers without a connection
- Given a download started with a cover available
- Then the cover is saved next to the video
- And the list and the folder mosaic show it without network

Scenario: one download at a time
- Given a download is running
- When the user starts another one
- Then the second one waits in the queue
- And it starts when the first one ends or is cancelled

Scenario: interrupted download
- Given a download was running when the app closed
- When the app starts again
- Then the item shows as failed and can be retried

Scenario: sign out
- Given there are downloaded items
- When the user signs out
- Then the files and their records are deleted

Scenario: no secrets stored
- Then no URL or credential is written to preferences, files or logs
