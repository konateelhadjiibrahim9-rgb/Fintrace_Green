const { initializeFirebase } = require('./src/config/firebase');
const { getFirestore } = require('firebase-admin/firestore');

async function testFirestoreUpdate() {
  try {
    // Initialize Firebase
    initializeFirebase();
    const db = getFirestore();

    // Get a user document
    const userDoc = await db.collection('users').where('email', '==', 'yaya@gmail.com').get();
    
    if (userDoc.empty) {
      console.log('❌ User not found');
      return;
    }

    const user = userDoc.docs[0];
    const userId = user.id;
    const userData = user.data();

    console.log('📋 User before update:', userData.fullName);

    // Update the user
    await db.collection('users').doc(userId).update({
      'profile.fullName': 'YAYA KONATE - TEST SYNC',
      'updatedAt': new Date()
    });

    console.log('✅ User updated successfully');

    // Verify the update
    const updatedDoc = await db.collection('users').doc(userId).get();
    const updatedData = updatedDoc.data();
    console.log('📋 User after update:', updatedData.profile.fullName);

    process.exit(0);
  } catch (error) {
    console.error('❌ Error:', error.message);
    process.exit(1);
  }
}

testFirestoreUpdate();
