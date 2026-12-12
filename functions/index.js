const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();

exports.sendMessageNotification = onDocumentCreated(
  "chats/{chatId}/messages/{messageId}",
  async (event) => {
    const snap = event.data;
    if (!snap) return;

    const msg = snap.data();
    const { senderId, receiverId, message } = msg;
    const { chatId } = event.params;

    if (!senderId || !receiverId || senderId === receiverId || !message) {
      return;
    }

    const db = admin.firestore();
    const [senderDoc, tokensSnap] = await Promise.all([
      db.collection("users").doc(senderId).get(),
      db.collection("users").doc(receiverId).collection("fcmTokens").get(),
    ]);

    if (tokensSnap.empty) return;

    const senderName = senderDoc.exists ? senderDoc.data().name || "Convo" : "Convo";
    const tokens = tokensSnap.docs.map((d) => d.id);

    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: `New message from ${senderName}`,
        body: message.length > 140 ? `${message.slice(0, 137)}...` : message,
      },
      data: {
        chatId,
        senderId,
        senderName,
      },
      android: {
        priority: "high",
        notification: {
          channelId: "convo_messages",
        },
      },
    });

    const invalidDeletes = [];
    response.responses.forEach((res, idx) => {
      if (!res.success) {
        const code = res.error?.code;
        if (
          code === "messaging/invalid-registration-token" ||
          code === "messaging/registration-token-not-registered"
        ) {
          invalidDeletes.push(
            db
              .collection("users")
              .doc(receiverId)
              .collection("fcmTokens")
              .doc(tokens[idx])
              .delete()
          );
        }
      }
    });

    await Promise.all(invalidDeletes);
  }
);
