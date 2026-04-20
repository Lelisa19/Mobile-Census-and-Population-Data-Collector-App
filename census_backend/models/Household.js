const mongoose = require('mongoose');

const memberSchema = new mongoose.Schema(
  {
    fullName: { type: String, required: true, trim: true },
    age: { type: Number, required: true, min: 0 },
    gender: { type: String, required: true, trim: true },
    educationLevel: { type: String, required: true, trim: true },
    employmentStatus: { type: String, required: true, trim: true },
  },
  { _id: false }
);

const householdSchema = new mongoose.Schema(
  {
    householdId: { type: String, required: true, unique: true, trim: true },
    villageArea: { type: String, required: true, trim: true },
    gpsLocation: { type: String, required: true, trim: true },
    familySize: { type: Number, required: true, min: 1 },
    waterSource: { type: String, required: true, trim: true },
    electricityAvailability: { type: String, required: true, trim: true },
    housingType: { type: String, required: true, trim: true },
    members: { type: [memberSchema], default: [] },
    status: { type: String, enum: ['pending', 'synced'], default: 'pending' },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);

module.exports = mongoose.model('Household', householdSchema);
