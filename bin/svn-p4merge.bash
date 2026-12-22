#!/usr/bin/env bash
P4MERGE="/Applications/p4merge.app/Contents/Resources/launchp4merge"

# Subversion passes 5 arguments: base theirs mine merged wcfile
# $1 - original (base)
# $2 - incoming merge version (theirs)
# $3 - current working copy (mine)
# $4 - merged output destination
"${P4MERGE}" "$1" "$3" "$2" "$4"
