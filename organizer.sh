#!/bin/bash

# Set theme colors
export NEWT_COLORS='
root=,blue
window=,blue
border=white,blue
textbox=white,blue
button=black,white
'

# Show colorful banner
clear
echo -e "\033[44;97m=====================================\033[0m"
echo -e "\033[44;97m         🗂️  FILE ORGANIZER         \033[0m"
echo -e "\033[44;97m=====================================\033[0m"
echo
echo -e "\033[1;34mOrganize, Search, and Manage Files Easily!\033[0m"
echo
read -p "Press Enter to continue..." dummy

# Global log files
logfile="organizer_log.txt"
undo_file="undo_list.txt"

# Ask if recursive
ask_recursive() {
    whiptail --yesno "Include subdirectories?" 10 50
    return $?
}

# Ask move or copy
ask_move_or_copy() {
    ACTION=$(whiptail --title "Action" --menu "Move or Copy files?" 10 50 2 \
    "1" "Move" \
    "2" "Copy" 3>&1 1>&2 2>&3)
    [ "$ACTION" = "2" ] && echo "cp" || echo "mv"
}

# Core function
organize_files() {
    filetype="$1"
    shift
    extensions=("$@")

    folder=$(whiptail --title "Folder Creation" --inputbox "Enter name for $filetype folder:" 10 60 "$filetype" 3>&1 1>&2 2>&3)

    if [ $? -ne 0 ] || [ -z "$folder" ]; then
        whiptail --msgbox "No folder name provided. Skipping..." 10 40
        return
    fi

    mkdir -p "$folder"
    cmd=$(ask_move_or_copy)
    ask_recursive
    recursive=$?

    echo "[$(date)] $cmd $filetype files to $folder" >> "$logfile"
    > "$undo_file"

    for ext in "${extensions[@]}"; do
        if [ $recursive -eq 0 ]; then
            find . -type f -iname "*$ext" | while read file; do
                echo "$file" >> "$undo_file"
                $cmd "$file" "$folder/" 2>>"$logfile"
            done
        else
            for file in *"$ext"; do
                [ -f "$file" ] || continue
                echo "$PWD/$file" >> "$undo_file"
                $cmd "$file" "$folder/" 2>>"$logfile"
            done
        fi
    done
}

organize_all() {
    organize_images
    organize_audio
    organize_text
    organize_pdfs
    organize_videos
    organize_documents
}

organize_images() {
    organize_files "Images" ".jpg" ".jpeg" ".png" ".gif" ".bmp" ".svg"
}

organize_audio() {
    organize_files "Audio" ".mp3" ".wav" ".aac" ".flac" ".ogg"
}

organize_text() {
    organize_files "Text Files" ".txt" ".md" ".log"
}

organize_pdfs() {
    organize_files "PDFs" ".pdf"
}

organize_videos() {
    organize_files "Videos" ".mp4" ".mkv" ".avi" ".mov"
}

organize_documents() {
    organize_files "Documents" ".doc" ".docx" ".xls" ".xlsx" ".ppt" ".pptx"
}

organize_custom() {
    folder=$(whiptail --title "Custom Folder" --inputbox "Enter name for custom folder:" 10 60 "" 3>&1 1>&2 2>&3)
    ext=$(whiptail --title "Custom Extension" --inputbox "Enter file extension (e.g., .zip):" 10 60 "" 3>&1 1>&2 2>&3)

    if [ -z "$folder" ] || [ -z "$ext" ]; then
        whiptail --msgbox "No folder or extension provided. Skipping..." 10 40
        return
    fi

    organize_files "$folder" "$ext"
}

clean_empty_folders() {
    find . -type d -empty -not -path "." -exec rmdir {} \;
    whiptail --msgbox "Empty folders cleaned." 10 40
}

search_file() {
    keyword=$(whiptail --inputbox "Enter keyword or extension to search for:" 10 50 "" 3>&1 1>&2 2>&3)
    result=$(find . -type f -iname "*$keyword*")
    if [ -z "$result" ]; then
        whiptail --msgbox "No files found." 10 40
    else
        whiptail --title "Search Results" --msgbox "$result" 20 70
    fi
}

undo_last_move() {
    if [ ! -s "$undo_file" ]; then
        whiptail --msgbox "Nothing to undo!" 10 40
        return
    fi

    while read file; do
        base=$(basename "$file")
        find . -type f -name "$base" -exec mv {} "$(dirname "$file")/" \;
    done < "$undo_file"
    > "$undo_file"
    whiptail --msgbox "Undo complete." 10 40
}

# Main menu
while true; do
    CHOICE=$(whiptail --title "File Organizer Menu" --menu "Choose an option:" 20 70 12 \
    "1" "Organize All" \
    "2" "Organize Images" \
    "3" "Organize Audio" \
    "4" "Organize Text Files" \
    "5" "Organize PDF Files" \
    "6" "Organize Videos" \
    "7" "Organize Documents" \
    "8" "Organize by Custom Extension" \
    "9" "Search Files" \
    "10" "Undo Last Move" \
    "11" "Clean Empty Folders" \
    "12" "Exit" 3>&1 1>&2 2>&3)

    case $CHOICE in
        1) organize_all ;;
        2) organize_images ;;
        3) organize_audio ;;
        4) organize_text ;;
        5) organize_pdfs ;;
        6) organize_videos ;;
        7) organize_documents ;;
        8) organize_custom ;;
        9) search_file ;;
        10) undo_last_move ;;
        11) clean_empty_folders ;;
        12)
            whiptail --title "Goodbye" --msgbox "Thank you for using File Organizer!" 10 30
            break
            ;;
        *) whiptail --msgbox "Invalid choice!" 10 30 ;;
    esac
done
