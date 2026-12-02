if [ "$CONFIGURATION" == "Debug-app_test" ] || [ "$CONFIGURATION" == "Release-app_test" ]; then
  cp Runner/app_test/GoogleService-Info.plist Runner/GoogleService-Info.plist
elif [ "$CONFIGURATION" == "Debug-app_prod" ] || [ "$CONFIGURATION" == "Release-app_prod" ]; then
  cp Runner/app_prod/GoogleService-Info.plist Runner/GoogleService-Info.plist
fi

