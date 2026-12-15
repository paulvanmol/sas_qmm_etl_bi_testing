# Set the source and destination paths
$sourcePath = "D:\Program Files\SASHome\SASVersionedJarRepository\eclipse\plugins\"
$destinationPath = $sourcePath + "__old__\"

# Create the destination folder if it doesn't already exist
if (!(Test-Path $destinationPath)) {
    New-Item -ItemType Directory -Path $destinationPath
}

# Find all folders matching the specified patterns and move them to the destination folder
Get-ChildItem $sourcePath -Directory | Where-Object {$_.Name -match "^sas\.dbuilder\.versioncontrol\.(cvsplugin|svnplugin).*"} | Move-Item -Destination $destinationPath
# Find all folders matching the specified patterns and move them to the destination folder
Get-ChildItem $destinationPath -Directory | Where-Object {$_.Name -match "^sas\.dbuilder\.versioncontrol\.(git).*"} | Move-Item -Destination $sourcePath
