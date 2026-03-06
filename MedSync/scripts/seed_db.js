const admin = require('firebase-admin');

// IMPORTANT: Download your service account key from Firebase Console -> Project Settings -> Service Accounts
// Save it as 'serviceAccountKey.json' in this folder.
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

const hospitals = [
    {
        id: 'hosp-001',
        name: 'CareFlow Apollo Plus',
        location: 'Chennai, Tamil Nadu',
        totalBeds: 250,
        availableBeds: 45,
        icuAvailable: 12,
        freeDoctors: 8,
        waitTimeLimit: 30,
    },
    {
        id: 'hosp-002',
        name: 'Global Health City',
        location: 'Perumbakkam, Chennai',
        totalBeds: 500,
        availableBeds: 110,
        icuAvailable: 25,
        freeDoctors: 15,
        waitTimeLimit: 45,
    }
];

const doctors = [
    {
        uid: 'doc-001',
        name: 'Dr. Ramesh Kumar',
        email: 'ramesh@careflow.ai',
        role: 'doctor',
        specialization: 'Cardiologist',
        experience: '15 Years',
        image: 'https://images.unsplash.com/photo-1612349317150-e413f6a5b16d?q=80&w=2070&auto=format&fit=crop',
    },
    {
        uid: 'doc-002',
        name: 'Dr. Meena Iyer',
        email: 'meena@careflow.ai',
        role: 'doctor',
        specialization: 'Neurologist',
        experience: '12 Years',
        image: 'https://images.unsplash.com/photo-1594824476967-48c8b964273f?q=80&w=1974&auto=format&fit=crop',
    }
];

async function seed() {
    console.log('--- Starting Database Seed ---');

    // Seed Hospitals
    for (const hosp of hospitals) {
        await db.collection('hospitals').doc(hosp.id).set(hosp);
        console.log(`Added Hospital: ${hosp.name}`);
    }

    // Seed Doctors/Users
    for (const doc of doctors) {
        await db.collection('users').doc(doc.uid).set(doc);
        console.log(`Added Doctor: ${doc.name}`);
    }

    console.log('--- Seeding Complete ---');
    process.exit(0);
}

seed().catch(err => {
    console.error('Error seeding database:', err);
    process.exit(1);
});
