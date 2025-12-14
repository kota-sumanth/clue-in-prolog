1. Using SWI - Prolog, consult the file.

2. After consultation, use start_game to start the game.

3. The current player can be seen with the dynamic predicate current_turn/1. The 
current players location can be seen with the dynamic predicate player_location/2.
The current players hand can be seen using show_hand/1.

4. There are some changes that I have implemented. First, there are no dice rolls since
that would artifically inflate the length of the game. Each player starts in a particular location,
and each location is connected to the hall. There are also secret passages that correspond to how 
they would be in clue. Thus to move from room to room, unless it is a secret passage which
requies just 1 turn, requires 2 turns. I have made it such that it is also not required to move, and 
a suggestion can be made at the beggining of a turn.

5. Players can move using the move/2 rule. They can only move once per turn as per the dynamic predicate
moved/1, which is reset after every turn. They can also only move on their turn. 

6. On any players turn, they can suggest using the suggest/4 rule, but only when their current room
is the same as a suggestion room. Once a suggestion is made, the turn advances to the next player.

7. If a player does not want to make a suggestion, they can use advance_turn/1.

8. The cards that have been shown to a player can be seen with show_shown_cards/1.

9. Accusation can be done on any turn, and if it is correct, the player wins the game and the game starts
over, otherwise they are eliminated. Eliminated players cannot move or suggest, but they can refute, according
to the rules of clue. 


