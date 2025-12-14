
% ----- Rooms and Layout -----

room(kitchen).
room(library).
room(ballroom).
room(conservatory).
room(dining_room).
room(hall).
room(lounge).
room(study).
room(billiard_room).
room(doorway).

connected(kitchen, hall).
connected(library, hall).
connected(ballroom, hall).
connected(conservatory, hall).
connected(dining_room, hall).
connected(lounge, hall).
connected(study, hall).
connected(billiard_room, hall).
connected(doorway, hall).

path(R1, R2) :- connected(R1, R2).
path(R1, R2) :- connected(R2, R1).


% ----- Secret Passages -----

secret_passage(kitchen, study).
secret_passage(study, kitchen).
secret_passage(lounge, conservatory).
secret_passage(conservatory, lounge).


% ----- Characters and Positions -----

character(miss_scarlett).
character(colonel_mustard).
character(professor_plum).
character(mrs_peacock).
character(mr_green).
character(mrs_white).

start_position(miss_scarlett, lounge).
start_position(colonel_mustard, dining_room).
start_position(professor_plum, study).
start_position(mrs_peacock, library).
start_position(mr_green, doorway).
start_position(mrs_white, kitchen).


% ----- Weapons -----

weapon(candlestick).
weapon(revolver).
weapon(rope).
weapon(knife).
weapon(wrench).
weapon(lead_pipe).


% ----- Game State -----

:- dynamic(solution/3).
:- dynamic(player_location/2).
:- dynamic(current_turn/1).
:- dynamic(card/2).
:- dynamic(eliminated/1).
:- dynamic(shown_card/3).
:- dynamic(moved/1).

players([miss_scarlett, colonel_mustard, professor_plum, mrs_peacock, mr_green, mrs_white]).


% ----- Game Initialization -----

start_game :-
    retractall(player_location(_, _)),
    retractall(card(_, _)),
    retractall(solution(_, _, _)),
    retractall(current_turn(_)),
    retractall(eliminated(_)),
    retractall(shown_card(_, _, _)),
    init_players,
    init_turns,
    deal_cards,
    format('Game started. Players are in their starting positions.~n').

init_players :-
    forall(start_position(Player, Room), assert(player_location(Player, Room))).

init_turns :-
    assert(current_turn(miss_scarlett)).

generate_solution :-
    findall(C, character(C), Characters),
    findall(W, weapon(W), Weapons),
    findall(R, room(R), Rooms),
    % Remove the hall from the rooms list for the solution generation
    subtract(Rooms, [hall], RoomsWithoutHall),
    random_member(Suspect, Characters),
    random_member(Weapon, Weapons),
    random_member(Room, RoomsWithoutHall),  % Ensure the room isn't the hall
    assert(solution(Suspect, Weapon, Room)).

% ----- Deal Cards with Shuffling -----

deal_cards :-
    findall(C, character(C), Characters),
    findall(W, weapon(W), Weapons),
    findall(R, room(R), Rooms),
    generate_solution,
    solution(S, W, R),
    append([S, W, R], [S, W, R], SolutionCards),  % Adding the solution cards
    append(Characters, Weapons, Temp),
    append(Temp, Rooms, AllCards),
    subtract(AllCards, SolutionCards, DealCards),  % All cards excluding the solution cards
    shuffle(DealCards, ShuffledDeck),  % Shuffle the remaining cards
    players(PlayerList),
    deal_loop(ShuffledDeck, PlayerList).  % Deal shuffled cards


shuffle(List, Shuffled) :-
    random_permutation(List, Shuffled).


deal_loop([], _).
deal_loop(Cards, []) :- players(P), deal_loop(Cards, P).
deal_loop([Card|Rest], [P|Players]) :-
    assert(card(P, Card)),
    deal_loop(Rest, Players).


% ----- Movement -----

move(Player, _) :-
    eliminated(Player),
    format('~w has been eliminated and cannot move.~n', [Player]), !, fail.

move(Player, _) :-
    current_turn(CurrentPlayer), 
    Player \= CurrentPlayer,  % If it's not the current player's turn
    format('It is not ~w\'s turn to move.~n', [Player]), !, fail.

move(Player, _) :-
    moved(Player),  % If the player has already moved, don't allow another move
    format('~w has already moved this turn and cannot move again.~n', [Player]), !, fail.

move(Player, Destination) :-
    player_location(Player, Current),
    path(Current, Destination),
    retract(player_location(Player, Current)),
    assert(player_location(Player, Destination)),
    assert(moved(Player)),  % Mark the player as having moved
    format('~w moved from ~w to ~w.~n', [Player, Current, Destination]).

move(Player, Destination) :-
    player_location(Player, Current),
    secret_passage(Current, Destination),
    retract(player_location(Player, Current)),
    assert(player_location(Player, Destination)),
    assert(moved(Player)),  % Mark the player as having moved
    format('~w used a secret passage from ~w to ~w.~n', [Player, Current, Destination]).


% ----- Turn Handling -----

next_player(Current, Next) :-
    players(List),
    append(Prefix, [Current|Suffix], List),
    (Suffix = [Next|_] -> true ; List = [Next|_]).

advance_turn :-
    current_turn(Current),
    next_player(Current, Next),
    advance_to_valid(Next).

advance_to_valid(Player) :-
    (eliminated(Player) ->
        next_player(Player, Next),
        advance_to_valid(Next)
    ;
        retractall(current_turn(_)),
        assert(current_turn(Player)),
        retractall(moved(_)),  % Reset movement status for all players at the start of a turn
        format('Turn advanced to ~w.~n', [Player])
    ).


% ----- Suggestion Logic -----


suggest(Player, _, _, _) :-
    \+ current_turn(Player),  % If it's not the player's turn
    format('It is not ~w\'s turn to make a suggestion.~n', [Player]), !, fail.

suggest(Player, _, _, _) :-
    eliminated(Player),
    format('~w has been eliminated and cannot suggest.~n', [Player]), !, fail.

suggest(Player, Suspect, Weapon, SuggestedRoom) :-
    player_location(Player, ActualRoom),
    (SuggestedRoom \= ActualRoom ->
        format('Invalid suggestion: You must suggest the room you are currently in (~w).~n', [ActualRoom])
    ;
        format('~w suggests: ~w with the ~w in the ~w~n', [Player, Suspect, Weapon, SuggestedRoom]),
        disprove(Player, Suspect, Weapon, SuggestedRoom),advance_turn
    ).

disprove(Suggester, Suspect, Weapon, Room) :-
    players(Players),
    rotate_players(Players, Suggester, Ordered),
    disprove_loop(Ordered, Suggester, Suspect, Weapon, Room).

disprove_loop([], _, _, _, _) :-
    format('No one could disprove the suggestion.~n').

disprove_loop([Player|Rest], Suggester, Suspect, Weapon, Room) :-
    % Get all cards the player has
    findall(Card, card(Player, Card), Cards),
    % Check if any of the suggested cards match a card in the player's hand
    intersection([Suspect, Weapon, Room], Cards, [ShownCard|_]),
    % If a match is found, show the card and end disproving
    format('~w disproved the suggestion by showing ~w.~n', [Player, ShownCard]),
    assert(shown_card(Player, Suggester, ShownCard)), !.

disprove_loop([_|Rest], Suggester, Suspect, Weapon, Room) :-
    % Continue to next player if no card was shown
    disprove_loop(Rest, Suggester, Suspect, Weapon, Room).



rotate_players(List, First, Rotated) :-
    append(Before, [First|After], List),
    append(After, Before, Tail),
    append([First], Tail, Rotated).


% ----- Accusation + Game End -----

accuse(Player, Suspect, Weapon, Room) :-
    (eliminated(Player) ->
        format('~w has already been eliminated and cannot accuse.~n', [Player])
    ;
        format('~w accuses: ~w with the ~w in the ~w~n', [Player, Suspect, Weapon, Room]),
        (solution(Suspect, Weapon, Room) ->
            format('Correct! ~w wins the game!~n', [Player]), start_game
        ;
            format('Wrong! ~w is eliminated from the game.~n', [Player]),
            assert(eliminated(Player)),
            check_game_over
        )
    ).

check_game_over :-
    players(All),
    findall(P, (member(P, All), \+ eliminated(P)), Remaining),
    (Remaining = [Winner] ->
        format('All other players have been eliminated. ~w wins by default!~n', [Winner])
    ;
        true).

% ----- Viewing Player Cards -----

show_hand(Player) :-
    eliminated(Player),
    format('~w has been eliminated and cannot view cards.~n', [Player]), !, fail.

show_hand(Player) :-
    \+ character(Player),
    format('~w is not a valid player.~n', [Player]), !, fail.

show_hand(Player) :-
    findall(Card, card(Player, Card), Cards),
    format('~w has the following cards: ~w~n', [Player, Cards]).


% ----- Viewing Shown Cards History -----

show_shown_cards :-
    findall((Shower, Suggester, Card), shown_card(Shower, Suggester, Card), Records),
    ( Records = [] ->
        format('No cards have been shown yet.~n')
    ;
        forall(member((Shower, Suggester, Card), Records),
            format('~w showed ~w to ~w.~n', [Shower, Card, Suggester])
        )
    ).

show_shown_cards_for(Player) :-
    findall((Shower, Card), shown_card(Shower, Player, Card), Records),
    ( Records = [] ->
        format('No cards have been shown to ~w yet.~n', [Player])
    ;
        forall(member((Shower, Card), Records),
            format('~w showed ~w to ~w.~n', [Shower, Card, Player])
        )
    ).


