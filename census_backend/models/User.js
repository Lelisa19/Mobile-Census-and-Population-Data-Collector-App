const mongoose = require('mongoose');
const bcrypt = require('bcryptjs');
const { v4: uuidv4 } = require('uuid');

const userSchema = new mongoose.Schema(
  {
    userId: { type: String, default: uuidv4, required: true, unique: true },
    fullName: { type: String, required: true, trim: true },
    role: { type: String, enum: ['Admin', 'Supervisor', 'Field Enumerator'], default: 'Field Enumerator' },
    email: { type: String, required: true, unique: true, lowercase: true, trim: true },
    password: { type: String, required: true, minlength: 6 },
    employeeId: { type: String, required: true, unique: true, trim: true },
    phone: { type: String, default: '+251 91 123 4567' },
    assignedDistrict: { type: String, default: 'Zone 3-A, Addis Ababa' },
    coverageArea: { type: String, default: 'Bole, Merkato, Piazza Subcities' },
    passwordResetToken: { type: String, select: false },
    passwordResetExpires: { type: Date, select: false },
  },
  { timestamps: true }
);

userSchema.pre('save', async function hashPassword(next) {
  if (!this.isModified('password')) return next();
  this.password = await bcrypt.hash(this.password, 10);
  next();
});

userSchema.methods.comparePassword = function comparePassword(rawPassword) {
  return bcrypt.compare(rawPassword, this.password);
};

module.exports = mongoose.model('User', userSchema);
