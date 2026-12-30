/** The company's public WhatsApp and phone number, as +9665XXXXXXXX. Empty until the owner gives one. */
export const contactPhone = /^\+\d{8,15}$/.test(process.env.NEXT_PUBLIC_CONTACT_PHONE ?? "") ? process.env.NEXT_PUBLIC_CONTACT_PHONE! : null;
