import { jsPDF } from 'jspdf';
import { auditService } from './auditService';

export const pdfService = {
  async generatePrescriptionPdf(appointmentData: Record<string, any>): Promise<void> {
    // Audit Log for accessing and exporting PHI
    await auditService.log({
      action: 'exported',
      resource: 'prescription_pdf',
      patientId: appointmentData.patientId || 'unknown'
    });

    const doc = new jsPDF();
    const date = appointmentData.time 
      ? new Date(appointmentData.time).toLocaleDateString('en-US', { day: '2-digit', month: 'short', year: 'numeric' })
      : 'N/A';

    // Header
    doc.setFontSize(24);
    doc.setFont('helvetica', 'bold');
    doc.text('MedSync Prescription', 20, 30);
    
    doc.setFontSize(14);
    doc.setFont('helvetica', 'normal');
    doc.text(appointmentData.hospitalName || 'General Medical Center', 20, 40);

    doc.setFontSize(12);
    doc.text(`Date: ${date}`, 140, 30);
    doc.text(`ID: ${(appointmentData.id || 'N/A').substring(0, 8)}`, 140, 38);

    doc.setLineWidth(0.5);
    doc.line(20, 45, 190, 45);

    // Patient Info
    doc.setFontSize(16);
    doc.setFont('helvetica', 'bold');
    doc.text('Patient Details', 20, 60);
    
    doc.setFontSize(12);
    doc.setFont('helvetica', 'normal');
    doc.text(`Name: ${appointmentData.patientName || 'Unknown'}`, 20, 70);
    doc.text(`Age: ${appointmentData.patientAge || appointmentData.age || 'N/A'}`, 20, 78);
    doc.text(`History: ${appointmentData.patientHistory || 'None'}`, 20, 86);
    
    doc.setFont('helvetica', 'bold');
    doc.text('Reported Symptoms:', 20, 98);
    doc.setFont('helvetica', 'normal');
    
    // Auto wrap text
    const splitSymptoms = doc.splitTextToSize(appointmentData.patientSymptoms || 'None', 170);
    doc.text(splitSymptoms, 20, 106);

    let nextY = 106 + (splitSymptoms.length * 6) + 10;

    // AI Triage
    doc.setFontSize(14);
    doc.setFont('helvetica', 'bold');
    doc.setTextColor(0, 51, 153);
    doc.text('Initial AI Analysis', 20, nextY);
    
    doc.setFontSize(12);
    doc.setFont('helvetica', 'normal');
    doc.setTextColor(0, 0, 0);
    nextY += 10;
    doc.text(`Suggested Remedy: ${appointmentData.ai_remedy || 'N/A'}`, 20, nextY);
    nextY += 8;
    doc.text(`Specified Medicine: ${appointmentData.ai_medicine || 'N/A'}`, 20, nextY);
    
    nextY += 20;

    // Doctor's Final Advice
    doc.setFontSize(14);
    doc.setFont('helvetica', 'bold');
    doc.setTextColor(0, 102, 0);
    doc.text("Doctor's Medical Advice", 20, nextY);
    
    doc.setFontSize(12);
    doc.setFont('helvetica', 'normal');
    doc.setTextColor(0, 0, 0);
    nextY += 10;
    
    const docOpinion = appointmentData.doctor_opinion || 'The doctor has reviewed and confirmed the AI-led triage suggestion. Follow the remedy and medicine listed above.';
    const splitOpinion = doc.splitTextToSize(docOpinion, 170);
    doc.text(splitOpinion, 20, nextY);

    nextY += (splitOpinion.length * 6) + 30;

    // Signature Area
    doc.setLineWidth(0.2);
    doc.line(120, nextY, 190, nextY);
    doc.setFont('helvetica', 'bold');
    doc.text(`Dr. ${appointmentData.doctorName || 'Medical Professional'}`, 120, nextY + 8);
    doc.setFontSize(10);
    doc.setFont('helvetica', 'normal');
    doc.text('Authorized Signature', 120, nextY + 14);

    // Footer
    doc.setTextColor(150, 150, 150);
    doc.text('This is a digitally generated prescription from MedSync AI.', 105, 280, { align: 'center' });

    // Download
    doc.save(`MedSync_Prescription_${appointmentData.id || 'N/A'}.pdf`);
  }
};
