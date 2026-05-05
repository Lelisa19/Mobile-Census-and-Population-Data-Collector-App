const mongoose = require('mongoose');
const { v4: uuidv4 } = require('uuid');

const memberSchema = new mongoose.Schema(
  {
    memberId: { type: String, default: uuidv4, required: true, unique: true },
    fullName: { type: String, required: true, trim: true },
    relationToHead: { type: String, required: true, trim: true, default: 'Head', enum: ['Head', 'Spouse', 'Child', 'Other'] },
    age: { type: Number, required: true, min: 0 },
    gender: { type: String, required: true, trim: true, enum: ['Male', 'Female'] },
    educationLevel: { type: String, required: true, trim: true },
    employmentStatus: { type: String, required: true, trim: true },
  },
  { _id: false }
);

const householdSchema = new mongoose.Schema(
  {
    householdId: { type: String, default: uuidv4, required: true, unique: true, trim: true },
    villageArea: { type: String, required: true, trim: true },
    gpsLocation: { type: String, required: true, trim: true },
    familySize: { type: Number, required: true, min: 1 },
    waterSource: { type: String, required: true, trim: true },
    electricityAvailability: { type: String, required: true, trim: true },
    housingType: { type: String, required: true, trim: true },
    members: { type: [memberSchema], default: [] },
    status: { type: String, enum: ['pending', 'synced'], default: 'pending' },
    version: { type: Number, default: 1 },
    clientUpdatedAt: { type: Date },
    createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true }
);

// Indexes for scale
householdSchema.index({ householdId: 1 });
householdSchema.index({ createdBy: 1 });
householdSchema.index({ status: 1 });
householdSchema.index({ villageArea: 1 });
householdSchema.index({ updatedAt: -1 });

// Advanced Data Validation
householdSchema.pre('validate', function(next) {
  // 1. Cross-field validation: Family size must equal the number of members provided.
  if (this.members && this.members.length > 0) {
    if (this.familySize !== this.members.length) {
      return next(new Error(`Validation Error: familySize (${this.familySize}) must equal the number of members (${this.members.length}).`));
    }
  }

  // 2. Logical validation: Parent (Head/Spouse) age > child age
  const parents = this.members.filter(m => m.relationToHead === 'Head' || m.relationToHead === 'Spouse');
  const children = this.members.filter(m => m.relationToHead === 'Child');

  if (parents.length > 0 && children.length > 0) {
    const minParentAge = Math.min(...parents.map(p => p.age));
    const maxChildAge = Math.max(...children.map(c => c.age));

    if (minParentAge <= maxChildAge + 12) { // Assuming at least a 12-year gap realistically
      return next(new Error(`Validation Error: Parent age (${minParentAge}) must be significantly greater than child age (${maxChildAge}).`));
    }
  }

  next();
});

// Pre-save hook for duplicate detection (same GPS + same household head)
householdSchema.pre('save', async function(next) {
  if (this.isNew || this.isModified('gpsLocation') || this.isModified('members')) {
    const headMember = this.members.find(m => m.relationToHead === 'Head');
    
    if (headMember) {
      // Look for an existing household with same GPS and a Head with the same name
      const duplicate = await this.constructor.findOne({
        _id: { $ne: this._id }, // Exclude current document
        gpsLocation: this.gpsLocation,
        'members': { 
          $elemMatch: { 
            relationToHead: 'Head', 
            fullName: headMember.fullName 
          } 
        }
      });

      if (duplicate) {
        return next(new Error(`Duplicate Error: A household at this GPS location with the head '${headMember.fullName}' already exists.`));
      }
    }
  }
  next();
});

module.exports = mongoose.model('Household', householdSchema);
