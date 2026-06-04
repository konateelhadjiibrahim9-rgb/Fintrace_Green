# Script pour mettre à jour firebase.json avec la configuration Firestore
$jsonContent = @'
{
  "flutter": {
    "platforms": {
      "android": {
        "default": {
          "projectId": "fintrace-green",
          "appId": "1:977433710599:android:5f2d1f9b6c6b53b143daa2",
          "fileOutput": "android/app/google-services.json"
        }
      },
      "ios": {
        "default": {
          "projectId": "fintrace-green",
          "appId": "1:977433710599:ios:aca0cd6efc2c098a43daa2",
          "uploadDebugSymbols": false,
          "fileOutput": "ios/Runner/GoogleService-Info.plist"
        }
      },
      "macos": {
        "default": {
          "projectId": "fintrace-green",
          "appId": "1:977433710599:ios:aca0cd6efc2c098a43daa2",
          "uploadDebugSymbols": false,
          "fileOutput": "macos/Runner/GoogleService-Info.plist"
        }
      },
      "web": {
        "default": {
          "projectId": "fintrace-green",
          "appId": "1:977433710599:web:20792629a00d5eb943daa2",
          "fileOutput": "web/firebase-config.js"
        }
      },
      "windows": {
        "default": {
          "projectId": "fintrace-green",
          "appId": "1:977433710599:web:aa912270d25bcf5b43daa2"
        }
      }
    }
  },
  "firestore": {
    "rules": "firestore.rules",
    "indexes": "firestore.indexes.json"
  },
  "hosting": {
    "public": "build/web",
    "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
    "rewrites": [
      {
        "source": "**",
        "destination": "/index.html"
      }
    ]
  }
}
'@

$jsonContent | Out-File -FilePath "firebase.json" -Encoding UTF8
Write-Host "firebase.json mis a jour avec succes!"
Write-Host "Configuration Firestore ajoutee:"
Write-Host "  - rules: firestore.rules"
Write-Host "  - indexes: firestore.indexes.json"
