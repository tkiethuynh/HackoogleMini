#!/bin/sh

attempt=7
max_sleep=20
current_sleep=1

echo "Attempt number 1 to start LHP."
/bin/logwrapper /data/lhp/localhome

echo "Sleep for 1 second before restarting LHP."
sleep 1
echo "Attempt number 2 to start LHP."
/bin/logwrapper /data/lhp/localhome

echo "Sleep for 2 seconds before restarting LHP."
sleep 2
echo "Attempt number 3 to start LHP."
/bin/logwrapper /data/lhp/localhome

echo "Sleep for 4 seconds before restarting LHP."
sleep 4
echo "Attempt number 4 to start LHP."
/bin/logwrapper /data/lhp/localhome

echo "Sleep for 8 seconds before restarting LHP."
sleep 8
echo "Attempt number 5 to start LHP."
/bin/logwrapper /data/lhp/localhome

echo "Sleep for 16 seconds before restarting LHP."
sleep 16
echo "Attempt number 6 to start LHP."
/bin/logwrapper /data/lhp/localhome

echo "Sleep for 20 seconds before restarting LHP."
sleep 20
while true; do
    echo "Attempt number $attempt to start LHP."
    /bin/logwrapper /data/lhp/localhome

    attempt=$((attempt+1))

    echo "Sleep for $max_sleep before restarting LHP."
    sleep $max_sleep

    #next_sleep=$((current_sleep*2))
    #echo "potential next sleep is $next_sleep."

    # Below are the failed attempts of doing the unrolled code above in this loop.
    # The old gods and the new were not able to find a solution. Feel free to try your hand, mortal.
    #current_sleep=$(($current_sleep * 2 < $max_sleep ? $current_sleep * 2 : $max_sleep))
    #current_sleep=$((next_sleep<max_sleep ? next_sleep : max_sleep))
    #current_sleep=$( (( $next_sleep <= $max_sleep )) && echo "$next_sleep" || echo "$max_sleep" )
    #current_sleep=$( [ $next_sleep -le $max_sleep ] && echo "$next_sleep" || echo "$max_sleep" )
    #if "$next_sleep" -le "$max_sleep" ; then current_sleep=$next_sleep; else current_sleep="$max_sleep"; fi
done
