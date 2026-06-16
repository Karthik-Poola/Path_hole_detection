#!/usr/bin/env node

/**
 * Firebase Configuration Helper
 * This script helps you set up Firebase configuration for your Pothole Guard AI app
 */

const readline = require('readline');

const rl = readline.createInterface({
  input: process.stdin,
  output: process.stdout
});

console.log('\n========================================');
console.log('  Firebase Configuration Helper');
console.log('========================================\n');
console.log('This script will help you configure Firebase for your app.\n');

console.log('1. Create a Firebase Project:');
console.log('   → Go to https://console.firebase.google.com/');
console.log('   → Click "Create a project"');
console.log('   → Follow the steps\n');

console.log('2. Enable Authentication:');
console.log('   → Go to Authentication → Get started');
console.log('   → Click "Sign-in method" tab');
console.log('   → Enable "Email/Password" provider\n');

console.log('3. Create Firestore Database:');
console.log('   → Go to Firestore Database → Create database');
console.log('   → Select "Start in test mode"');
console.log('   → Choose a location (e.g., us-central)');
console.log('   → Click "Done"\n');

console.log('4. Get Web App Configuration:');
console.log('   → Go to Project Settings (gear icon)');
console.log('   → Scroll to "Your apps" section');
console.log('   → Click the web icon (</>)');
console.log('   → Register app with nickname: pothole-guard-web');
console.log('   → Click "Register app"');
console.log('   → Copy the firebaseConfig object\n');

rl.question('Do you have a Firebase project ready? (y/n): ', (answer) => {
  if (answer.toLowerCase() === 'y' || answer.toLowerCase() === 'yes') {
    console.log('\nGreat! Now we need your Firebase config.\n');
    console.log('Please provide the following from your firebaseConfig object:\n');

    rl.question('Project ID: ', (projectId) => {
      rl.question('apiKey: ', (apiKey) => {
        rl.question('appId: ', (appId) => {
          rl.question('messagingSenderId: ', (messagingSenderId) => {
            console.log('\n========================================');
            console.log('  Your Firebase Configuration');
            console.log('========================================\n');

            const config = {
              projectId,
              apiKey,
              appId,
              messagingSenderId,
              authDomain: `${projectId}.firebaseapp.com`,
              storageBucket: `${projectId}.appspot.com`
            };

            console.log('Update your lib/firebase_options.dart file with:\n');
            console.log(JSON.stringify(config, null, 2));
            console.log('\n========================================\n');

            console.log('Next steps:\n');
            console.log('1. Copy the above values to lib/firebase_options.dart');
            console.log('2. Run: flutter clean && flutter pub get');
            console.log('3. Run: flutter run -d chrome\n');

            rl.close();
          });
        });
      });
    });
  } else {
    console.log('\nNo problem! Follow these steps to create one:\n');
    console.log('Step-by-step guide:');
    console.log('1. Open https://console.firebase.google.com/');
    console.log('2. Click "Add project"');
    console.log('3. Enter project name: pothole-guard-ai');
    console.log('4. Click "Continue"');
    console.log('5. Disable Google Analytics (optional)');
    console.log('6. Click "Create project"');
    console.log('7. Wait for project creation');
    console.log('8. Follow the steps above to get your config\n');

    rl.close();
  }
});