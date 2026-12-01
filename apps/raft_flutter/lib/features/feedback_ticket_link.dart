String? feedbackTicketUrl({
  required Uri origin,
  required String? slug,
  required String ticketId,
}) {
  if (slug == null || slug.isEmpty) return null;
  return '${origin.origin}/s/$slug/settings/feedback/ticket/'
      '${Uri.encodeComponent(ticketId)}';
}
