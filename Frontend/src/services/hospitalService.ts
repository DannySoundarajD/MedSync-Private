import { HospitalInfo } from '../models/HospitalModel';

export const hospitalService = {
  _hospitals: [
    {
      id: 'H1',
      name: 'City General Hospital',
      location: 'Downtown',
      availableBeds: 12,
      totalBeds: 100,
      freeDoctors: 5,
      totalDoctors: 40,
      estimatedWaitTime: 20 * 60000, // 20 mins
      icuAvailable: 2,
    },
    {
      id: 'H2',
      name: 'Sunrise Medical Center',
      location: 'Suburbs',
      availableBeds: 3,
      totalBeds: 80,
      freeDoctors: 1,
      totalDoctors: 30,
      estimatedWaitTime: 120 * 60000, // 2 hours
      icuAvailable: 0,
    },
    {
      id: 'H3',
      name: 'Metropolitan Hospital',
      location: 'Midtown',
      availableBeds: 25,
      totalBeds: 150,
      freeDoctors: 12,
      totalDoctors: 60,
      estimatedWaitTime: 15 * 60000, // 15 mins
      icuAvailable: 8,
    },
  ] as HospitalInfo[],

  async getHospitals(): Promise<HospitalInfo[]> {
    // Simulate network delay
    return new Promise(resolve => {
      setTimeout(() => {
        resolve([...this._hospitals]);
      }, 800);
    });
  },

  async updateHospitalStatus(
    hospitalId: string, 
    bedsChange?: number, 
    docBusy?: boolean
  ): Promise<void> {
    const index = this._hospitals.findIndex(h => h.id === hospitalId);
    if (index !== -1) {
      // Logic to mutate data for simulation
      if (bedsChange !== undefined) {
        this._hospitals[index].availableBeds = Math.max(0, this._hospitals[index].availableBeds + bedsChange);
      }
      // Note: docBusy mutation logic would go here if needed.
    }
  }
};
