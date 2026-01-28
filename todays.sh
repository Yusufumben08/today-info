#!/bin/bash

askAI() {
    curl -s https://ai.hackclub.com/proxy/v1/chat/completions \
            -H "Authorization: Bearer $API_KEY" \
            -H "Content-Type: application/json" \
            -d '{"model": "openai/gpt-oss-120b", "messages": [{"role": "user", "content": "'"$1"'"}]}' | jq -r '.choices[0].message.content' 2>/dev/null
}

getValue() {
    grep "^$1:" "$save_location" 2>/dev/null | cut -d: -f2- | sed 's/^[[:space:]]*//;s/[[:space:]]*$//'
}

setValue() {
    local key="$1"
    local value="$2"
    if [ -f "$save_location" ] && grep -q "^$key:" "$save_location"; then
        sed -i "s|^$key:.*|$key: $value|" "$save_location"
    else
        echo "$key: $value" >> "$save_location"
    fi
}

checkDate() {
    local TODAY=$(date +%Y-%m-%d)
    local SavedDate=$(getValue "Date")
    if [ "$SavedDate" != "$TODAY" ]; then
        echo "Date: $TODAY" > "$save_location"
    fi
}

API_KEY=$(cat ~/.todays_api_key 2>/dev/null)

save_location="$HOME/.todays_config"

if [ $# -eq 0 ]; then
    echo "Usage: todays --help"
    exit 1
fi

if [[ "$1" == "-help" ]]; then
    echo "Usage: todays [option]"
    echo "Options:"
    echo "  holiday                 - Fetch today's holiday for the specified country (Gets location from IP by default)"
    echo "  date                    - Display today's date"
    echo "  objective               - Suggest a random daily objective"
    echo "  weather                 - Show today's weather (might lag or fail sometimes, the api seems to randomly not respond)"
    echo "  number                  - Generate a daily lucky number"
    echo "  fortune                 - Provide a daily fortune or advice"
    echo "  fact                    - Share an interesting fact about today"
    echo "  --install               - Install the script to /usr/local/bin for global access"
    echo "  --uninstall             - Uninstall the script from /usr/local/bin"
    echo "  --setkey [API_KEY]     - Set your custom API key for AI requests"
    exit 0
elif [ "$1" == "--install" ]; then
    sudo cp todays.sh /usr/local/bin/todays
    sudo chmod +x /usr/local/bin/todays
    echo "Script installed successfully. You can now use 'todays' command from anywhere."
    exit 0
elif [ "$1" == "--uninstall" ]; then
    sudo rm /usr/local/bin/todays
    echo "Script uninstalled successfully."
    exit 0
elif [ "$1" == "--setkey" ]; then
    if [ -z "$2" ]; then
        echo "Please provide an API key." >&2
        exit 1
    else
        API_KEY="$2"
        echo "$API_KEY" > ~/.todays_api_key
        echo "API key set successfully."
        exit 0
    fi
fi

if [ -z "$API_KEY" ]; then
    echo "API key not set. Please add your key to ~/.todays_api_key"
    exit 1
fi

if [[ "$1" =~ ^[Hh]oliday[s]?$ ]]; then

    COUNTRY="${2:-US}"
    Prompt="Is there any special day (holiday, observance, event, any type of special day even if its not well known) today ($(date +%Y-%m-%d))? If yes, respond with the name of the holiday/event only. If no, respond with an empty string."
    HOLIDAY=$(askAI "$Prompt")
    if [ -z "$HOLIDAY" ]; then
        echo "There are no holidays today." >&2
    else
        echo "Today's Holiday: $HOLIDAY"
    fi
elif [[ "$1" =~ ^[Dd]ate?$ ]]; then
    echo "Today is the $(date +%d)th of $(date +%m), $(date +%Y)."
elif [[ "$1" =~ ^[Oo]bjective?$ ]]; then
    checkDate
    SavedObjective=$(getValue "Objective")
    if [ -n "$SavedObjective" ]; then
        echo "Today's Objective: $SavedObjective"
        exit 0
    fi
    ObjectiveList=("Run a mile" "Walk 10,000 steps" "Do 20 push-ups" "Stretch for 10 minutes" "Go to the gym" "Do a home workout" "Drink 2 liters of water" "Sleep 8 hours" "Go for a bike ride" "Try a new sport" "Meditate for 5 minutes" "Meditate for 15 minutes" "Write down 3 gratitudes" "Take a break without screens" "Practice deep breathing" "Go outside for fresh air" "Reflect on the day" "Journal one page" "Do nothing for 10 minutes" "Listen to calming music" "Read 10 pages" "Read one chapter" "Finish a book" "Watch an educational video" "Learn a new word" "Study for 30 minutes" "Learn a new concept" "Take an online course" "Practice a skill" "Teach someone something" "Finish a small task" "Complete a to-do list" "Organize your workspace" "Plan tomorrow" "Clean your inbox" "Start a new project" "Make progress on a project" "Finish a project" "Write a summary" "Review your goals" "Write a small script" "Fix a bug" "Refactor some code" "Learn a new language feature" "Build a tiny CLI tool" "Push a commit" "Open a pull request" "Read documentation" "Solve a coding challenge" "Deploy a small app" "Clean one room" "Do the dishes" "Do laundry" "Take out the trash" "Organize files" "Back up your data" "Declutter a drawer" "Cook a meal" "Meal prep for tomorrow" "Make a shopping list" "Send a message to a friend" "Call a family member" "Meet someone new" "Check in on someone" "Have a meaningful conversation" "Say thank you" "Give a compliment" "Apologize if needed" "Help someone" "Ask for help" "Start a new routine" "Stick to a routine for a day" "Wake up early" "Go to bed on time" "Track a habit" "Break a bad habit (for today)" "Set a personal goal" "Review personal progress" "Try something uncomfortable" "Step out of your comfort zone" "Visit a new place" "Try a new food" "Explore a hobby" "Watch a new genre" "Play a game" "Take a different route" "Learn a fun fact" "Do something spontaneous" "Treat yourself" "Have fun on purpose")
    Objective="${ObjectiveList[$RANDOM % ${#ObjectiveList[@]}]}"
    echo "Today's Objective: $Objective"
    setValue "Objective" "$Objective"
elif [[ "$1" =~ ^[Ww]eather?$ ]]; then
    WEATHER=$(curl -s "wttr.in?format=3")
    echo "$WEATHER"
elif [[ "$1" =~ ^[Nn]umber?$ ]]; then
    checkDate
    SavedNumber=$(getValue "Number")
    if [ -n "$SavedNumber" ]; then
        echo "Todays lucky number is: $SavedNumber"
        exit 0
    fi
    NUMBER=$((RANDOM % 100 + 1))
    echo "Todays lucky number is: $NUMBER"
    setValue "Number" "$NUMBER"
elif [[ "$1" =~ ^[Ff]ortune$ ]]; then
    checkDate
    SavedFortune=$(getValue "Fortune")
    if [ -n "$SavedFortune" ]; then
        echo "Today's Fortune: $SavedFortune"
        exit 0
    fi
    FORTUNE=$(curl -s https://api.adviceslip.com/advice | jq -r '.slip.advice')
    echo "Today's Fortune: $FORTUNE"
    setValue "Fortune" "$FORTUNE"
elif [[ "$1" =~ ^[Ff]act$ ]]; then
    checkDate
    SavedFact=$(getValue "Fact")
    if [ -n "$SavedFact" ]; then
        echo "Today's Fact: $SavedFact"
        exit 0
    fi
    MONTH=$(date +%B)
    DAY=$(date +%d)
    FACT=$(askAI "Tell me an interesting fact about today, $MONTH $DAY. Keep it concise.")
    echo "Today's Fact: $FACT"
    setValue "Fact" "$FACT"

else
    echo "Invalid option. Use -help to see available options." >&2
    exit 1

fi

