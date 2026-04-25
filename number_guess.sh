#!/bin/bash

set -e

PSQL="psql --username=freecodecamp --dbname=number_guess -t --no-align -c"

run_sql() {
	$PSQL "$1"
}

initialize_database() {
	TABLE_EXISTS=$(run_sql "SELECT to_regclass('public.users');")

	if [[ -z "$TABLE_EXISTS" ]]; then
		run_sql "CREATE TABLE users (
			user_id SERIAL PRIMARY KEY,
			username VARCHAR(22) UNIQUE NOT NULL,
			games_played INT NOT NULL DEFAULT 0,
			best_game INT
		);" >/dev/null
	fi
}

escape_sql() {
	printf "%s" "$1" | sed "s/'/''/g"
}

initialize_database

printf "Enter your username:\n"
read -r USERNAME

ESCAPED_USERNAME=$(escape_sql "$USERNAME")
USER_DATA=$(run_sql "SELECT games_played, best_game FROM users WHERE username = '$ESCAPED_USERNAME';")

if [[ -z "$USER_DATA" ]]; then
	run_sql "INSERT INTO users(username) VALUES('$ESCAPED_USERNAME');" >/dev/null
	printf "Welcome, %s! It looks like this is your first time here.\n" "$USERNAME"
else
	IFS='|' read -r GAMES_PLAYED BEST_GAME <<< "$USER_DATA"
	printf "Welcome back, %s! You have played %s games, and your best game took %s guesses.\n" "$USERNAME" "$GAMES_PLAYED" "$BEST_GAME"
fi

SECRET_NUMBER=${SECRET_NUMBER:-$((RANDOM % 1000 + 1))}
NUMBER_OF_GUESSES=0

printf "Guess the secret number between 1 and 1000:\n"

while true; do
	read -r GUESS

	if ! [[ $GUESS =~ ^-?[0-9]+$ ]]; then
		printf "That is not an integer, guess again:\n"
		continue
	fi

	NUMBER_OF_GUESSES=$((NUMBER_OF_GUESSES + 1))

	if (( GUESS > SECRET_NUMBER )); then
		printf "It's lower than that, guess again:\n"
	elif (( GUESS < SECRET_NUMBER )); then
		printf "It's higher than that, guess again:\n"
	else
		printf "You guessed it in %s tries. The secret number was %s. Nice job!\n" "$NUMBER_OF_GUESSES" "$SECRET_NUMBER"

		if [[ -z "$USER_DATA" ]]; then
			run_sql "UPDATE users SET games_played = 1, best_game = $NUMBER_OF_GUESSES WHERE username = '$ESCAPED_USERNAME';" >/dev/null
		else
			run_sql "UPDATE users SET games_played = games_played + 1, best_game = LEAST(best_game, $NUMBER_OF_GUESSES) WHERE username = '$ESCAPED_USERNAME';" >/dev/null
		fi

		break
	fi
done
