# Player labels

Scenario: title follows the playing episode
- Given an episode "S1 E2 · Two" is playing and the next one is "S1 E3 · Three"
- When the playlist advances to the next episode
- Then the top bar shows "Ep. 3: Three"
- And the previous label shows "Ep. 2"

Scenario: ends of the queue have no neighbour label
- Given the first episode of a queue is playing
- Then the previous label is empty

Scenario: movies and live channels show their name
- Given a movie or a live channel is playing
- Then the top bar shows its title
- And both neighbour labels are empty
