# Library actions

Scenario: saved item can be moved from the detail button
- Given a saved series in the default Series folder
- When the user taps the library button and chooses a custom folder
- Then `move` is called with the item key and the chosen folder id

Scenario: unsaved item can be added to a custom folder
- Given an unsaved movie and a custom folder exists
- When the user taps the library button and chooses the custom folder
- Then `add` is called with the movie key and the chosen folder id

Scenario: saved item can be removed from the menu
- Given a saved movie
- When the user taps the library button and chooses "Quitar de Mi lista"
- Then `remove` is called with the movie key

Scenario: menu options match the item type
- Given a movie detail screen
- When the library menu opens
- Then it lists Películas and custom folders
- And it does not list Series
