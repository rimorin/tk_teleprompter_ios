#!/bin/sh
# Archives a release and uploads it to App Store Connect for TestFlight.
# Raise CURRENT_PROJECT_VERSION in project.yml first: each upload needs a new build number.
# Needs the "Apple Distribution" certificate in the login keychain and the "Spoken App Store"
# provisioning profile; cloud signing is not used because the API key is not an Admin key.
set -eu
: "${ASC_KEY_ID:?set ASC_KEY_ID}" "${ASC_ISSUER_ID:?set ASC_ISSUER_ID}"
cd "$(dirname "$0")/.."
key="$HOME/.appstoreconnect/private_keys/AuthKey_$ASC_KEY_ID.p8"
auth="-authenticationKeyPath $key -authenticationKeyID $ASC_KEY_ID -authenticationKeyIssuerID $ASC_ISSUER_ID"
out=$(mktemp -d)
xcodegen generate
xcodebuild archive -project Teleprompter.xcodeproj -scheme Teleprompter -configuration Release \
  -destination 'generic/platform=iOS' -archivePath "$out/Spoken.xcarchive" -allowProvisioningUpdates $auth
xcodebuild -exportArchive -archivePath "$out/Spoken.xcarchive" -exportOptionsPlist scripts/ExportOptions.plist \
  -exportPath "$out/export" $auth
