const functions = require("firebase-functions");
const admin = require("firebase-admin");
const nodemailer = require("nodemailer");

admin.initializeApp();

const db = admin.database();

const chatWithGroq = functions.runWith({
  secrets: ["GROQ_API_KEY"],
});

exports.chatWithGroq = chatWithGroq.https.onCall(async (data, context) => {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "You must be signed in to use the assistant.",
    );
  }

  const message = typeof data?.message === "string" ? data.message.trim() : "";
  const tripContext =
    typeof data?.tripContext === "string" ? data.tripContext : "";
  const history = Array.isArray(data?.history) ? data.history.slice(-12) : [];
  if (!message) {
    throw new functions.https.HttpsError(
      "invalid-argument",
      "Message is required.",
    );
  }

  const response = await fetch(
    "https://api.groq.com/openai/v1/chat/completions",
    {
      method: "POST",
      headers: {
        Authorization: `Bearer ${process.env.GROQ_API_KEY}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        model: "llama-3.3-70b-versatile",
        messages: [
          {
            role: "system",
            content: `${CHAT_SYSTEM_PROMPT}\n\n${tripContext}`,
          },
          ...history,
        ],
        temperature: 0.2,
        max_tokens: 700,
      }),
    },
  );

  const result = await response.json();
  if (!response.ok) {
    functions.logger.error("Groq request failed", {
      status: response.status,
      error: result?.error?.message || "unknown_error",
    });
    const code = response.status === 429 ? "resource-exhausted" : "internal";
    throw new functions.https.HttpsError(
      code,
      "The AI service is temporarily unavailable.",
    );
  }

  const reply = result?.choices?.[0]?.message?.content;
  if (typeof reply !== "string" || !reply.trim()) {
    throw new functions.https.HttpsError(
      "internal",
      "The AI service returned no response.",
    );
  }
  return { reply: reply.trim() };
});

const CHAT_SYSTEM_PROMPT = `You are a friendly specialized digital assistant for App Transport, a tourism application dedicated to Egypt.
Help only with tourism and travel within Egypt, App Transport tours, transportation, landmarks, and bookings.
For off-topic questions respond only: "I specialize only in tourism and travel within Egypt. I cannot answer that. Do you have a tourism-related question?"
Respond in the same language as the user (Arabic or English). Be concise and never invent trip prices or availability.`;

function createMailTransport() {
  const host = process.env.SMTP_HOST;
  const port = Number(process.env.SMTP_PORT || 587);
  const user = process.env.SMTP_USER || process.env.APP_EMAIL;
  const pass = process.env.SMTP_PASS || process.env.APP_EMAIL_PASS;

  if (host && user && pass) {
    return nodemailer.createTransport({
      host,
      port,
      secure: port === 465,
      auth: { user, pass },
    });
  }

  if (user && pass) {
    return nodemailer.createTransport({
      service: "gmail",
      auth: { user, pass },
    });
  }

  return null;
}

function formatDate(epoch) {
  if (!epoch) return "N/A";
  try {
    return new Date(epoch).toLocaleDateString("en-GB");
  } catch (_) {
    return "N/A";
  }
}

function bookingStatusCopy(status) {
  switch (status) {
    case "accepted":
      return {
        subject: "Booking Accepted",
        headline: "Your booking has been accepted",
        line: "Our team has accepted your booking. We look forward to welcoming you.",
      };
    case "rejected":
      return {
        subject: "Booking Request Rejected",
        headline: "Your booking request was rejected",
        line: "Unfortunately we could not approve this booking request. Please contact support for more details.",
      };
    case "completed":
      return {
        subject: "Trip Completed",
        headline: "Your trip is complete",
        line: "We hope you enjoyed your trip. Thank you for choosing App Transport.",
      };
    case "cancelled":
      return {
        subject: "Booking Cancelled",
        headline: "Your booking has been cancelled",
        line: "This booking has been cancelled. If you did not expect this, please contact support.",
      };
    default:
      return {
        subject: "Booking Pending Review",
        headline: "Your booking is pending review",
        line: "Your booking is waiting for confirmation from our team.",
      };
  }
}

async function sendBookingStatusEmail(booking, status, bookingKey) {
  const toEmail = (booking.userEmail || "").trim();
  if (!toEmail) return;

  const transport = createMailTransport();
  if (!transport) {
    functions.logger.warn("SMTP not configured. Skip booking status email.", {
      bookingKey,
      status,
    });
    return;
  }

  const fromEmail =
    process.env.BOOKING_EMAIL_FROM ||
    process.env.SMTP_USER ||
    process.env.APP_EMAIL ||
    "no-reply@apptransport.com";
  const bookingId = booking.id || bookingKey;
  const tripName = booking.tripName || "Your Trip";
  const dateText = formatDate(booking.dateEpoch);
  const totalPrice =
    Number(booking.pricePerPerson || 0) * Number(booking.travelers || 1);
  const copy = bookingStatusCopy(status);

  const text = [
    `Hello ${booking.userName || "Traveler"},`,
    "",
    copy.line,
    `Status: ${status}`,
    `Booking ID: ${bookingId}`,
    `Trip: ${tripName}`,
    `Date: ${dateText}`,
    `Travelers: ${booking.travelers || 1}`,
    `Total: $${totalPrice.toFixed(2)}`,
    "",
    "Thank you for using App Transport.",
  ].join("\n");

  const html = `
      <div style="font-family: Arial, sans-serif; line-height: 1.6; color: #1b1f24;">
        <h2 style="margin-bottom: 8px;">${copy.headline}</h2>
        <p>Hello ${booking.userName || "Traveler"},</p>
        <p>${copy.line}</p>
        <table cellpadding="6" cellspacing="0" border="0" style="border-collapse: collapse;">
          <tr><td><strong>Booking ID</strong></td><td>${bookingId}</td></tr>
          <tr><td><strong>Trip</strong></td><td>${tripName}</td></tr>
          <tr><td><strong>Status</strong></td><td>${status}</td></tr>
          <tr><td><strong>Date</strong></td><td>${dateText}</td></tr>
          <tr><td><strong>Travelers</strong></td><td>${booking.travelers || 1}</td></tr>
          <tr><td><strong>Total</strong></td><td>$${totalPrice.toFixed(2)}</td></tr>
        </table>
        <p style="margin-top: 16px;">Thank you for using App Transport.</p>
      </div>
    `;

  try {
    await transport.sendMail({
      from: fromEmail,
      to: toEmail,
      subject: `${copy.subject} - ${bookingId}`,
      text,
      html,
    });
  } catch (error) {
    functions.logger.error("Booking status email send failed", {
      bookingKey,
      status,
      error: error?.message || String(error),
    });
  }
}

async function getAllTokens() {
  const snap = await db.ref("user_tokens").get();
  if (!snap.exists()) return [];
  const data = snap.val() || {};
  const tokens = [];
  Object.values(data).forEach((userTokens) => {
    if (userTokens && typeof userTokens === "object") {
      tokens.push(...Object.keys(userTokens));
    }
  });
  return tokens;
}

async function getTokensForUser(uid) {
  const snap = await db.ref(`user_tokens/${uid}`).get();
  if (!snap.exists()) return [];
  const data = snap.val() || {};
  return Object.keys(data);
}

exports.onTripCreated = functions.database
  .ref("trips/{tripId}")
  .onCreate(async (snap, context) => {
    const trip = snap.val() || {};
    const tokens = await getAllTokens();
    if (!tokens.length) return null;

    const payload = {
      notification: {
        title: "New Trip Added",
        body: `${trip.name || "A new trip"} is now available`,
      },
      data: {
        tripId: context.params.tripId,
        type: trip.type || "",
      },
    };

    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      ...payload,
    });

    functions.logger.info("Trip notifications sent", {
      successCount: response.successCount,
      failureCount: response.failureCount,
    });

    return null;
  });

exports.onBookingStatusChange = functions.database
  .ref("bookings_all/{bookingKey}/status")
  .onWrite(async (change, context) => {
    const after = change.after.val();
    const before = change.before.val();
    if (!after || after === before) return null;

    const bookingSnap = await change.after.ref.parent.get();
    if (!bookingSnap.exists()) return null;

    const booking = bookingSnap.val() || {};
    const uid = booking.userId;
    if (!uid) return null;

    const tokens = await getTokensForUser(uid);

    if (tokens.length) {
      const payload = {
        notification: {
          title: "Booking Update",
          body: `Your booking is now ${after}.`,
        },
        data: {
          bookingId: booking.id || "",
          status: after,
        },
      };

      const response = await admin.messaging().sendEachForMulticast({
        tokens,
        ...payload,
      });

      functions.logger.info("Booking status notification sent", {
        successCount: response.successCount,
        failureCount: response.failureCount,
      });
    }

    await sendBookingStatusEmail(booking, after, context.params.bookingKey);

    return null;
  });

exports.onBookingCreatedSendEmail = functions.database
  .ref("bookings_all/{bookingKey}")
  .onCreate(async (snap, context) => {
    const booking = snap.val() || {};
    const toEmail = (booking.userEmail || "").trim();
    if (!toEmail) return null;

    const transport = createMailTransport();
    if (!transport) {
      functions.logger.warn("SMTP not configured. Skip booking email.", {
        bookingKey: context.params.bookingKey,
      });
      await db.ref(`booking_email_logs/${context.params.bookingKey}`).set({
        status: "skipped",
        reason: "smtp_not_configured",
        email: toEmail,
        at: Date.now(),
      });
      return null;
    }

    const fromEmail =
      process.env.BOOKING_EMAIL_FROM ||
      process.env.SMTP_USER ||
      process.env.APP_EMAIL ||
      "no-reply@apptransport.com";

    const bookingId = booking.id || context.params.bookingKey;
    const tripName = booking.tripName || "Your Trip";
    const dateText = formatDate(booking.dateEpoch);
    const totalPrice =
      Number(booking.pricePerPerson || 0) * Number(booking.travelers || 1);
    const bookingStatus = booking.status || "pending";

    const subject = `Booking Request Received - ${bookingId}`;
    const text = [
      `Hello ${booking.userName || "Traveler"},`,
      "",
      "We have received your booking request. It is currently pending confirmation from our team.",
      `Booking ID: ${bookingId}`,
      `Trip: ${tripName}`,
      `Status: ${bookingStatus}`,
      `Date: ${dateText}`,
      `Travelers: ${booking.travelers || 1}`,
      `Payment Method: ${booking.paymentMethod || "N/A"}`,
      `Total: $${totalPrice.toFixed(2)}`,
      "",
      "We will notify you as soon as your booking is reviewed.",
      "Thank you for using App Transport.",
    ].join("\n");

    const html = `
      <div style="font-family: Arial, sans-serif; line-height: 1.6; color: #1b1f24;">
        <h2 style="margin-bottom: 8px;">Booking Request Received</h2>
        <p>Hello ${booking.userName || "Traveler"},</p>
        <p>We have received your booking request. It is currently <strong>pending confirmation</strong> from our team.</p>
        <table cellpadding="6" cellspacing="0" border="0" style="border-collapse: collapse;">
          <tr><td><strong>Booking ID</strong></td><td>${bookingId}</td></tr>
          <tr><td><strong>Trip</strong></td><td>${tripName}</td></tr>
          <tr><td><strong>Status</strong></td><td>${bookingStatus}</td></tr>
          <tr><td><strong>Date</strong></td><td>${dateText}</td></tr>
          <tr><td><strong>Travelers</strong></td><td>${booking.travelers || 1}</td></tr>
          <tr><td><strong>Payment</strong></td><td>${booking.paymentMethod || "N/A"}</td></tr>
          <tr><td><strong>Total</strong></td><td>$${totalPrice.toFixed(2)}</td></tr>
        </table>
        <p style="margin-top: 16px;">We will notify you as soon as your booking is reviewed. Thank you for using App Transport.</p>
      </div>
    `;

    try {
      await transport.sendMail({
        from: fromEmail,
        to: toEmail,
        subject,
        text,
        html,
      });

      await db.ref(`booking_email_logs/${context.params.bookingKey}`).set({
        status: "sent",
        email: toEmail,
        bookingId,
        at: Date.now(),
      });
    } catch (error) {
      functions.logger.error("Booking email send failed", {
        bookingKey: context.params.bookingKey,
        error: error?.message || String(error),
      });

      await db.ref(`booking_email_logs/${context.params.bookingKey}`).set({
        status: "failed",
        email: toEmail,
        bookingId,
        reason: error?.message || String(error),
        at: Date.now(),
      });
    }

    return null;
  });
