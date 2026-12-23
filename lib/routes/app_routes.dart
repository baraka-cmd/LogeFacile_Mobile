/// Noms des routes actives de LogeFacile.
abstract final class AppRoutes {
  static const splash = '/';
  static const onboarding = '/onboarding';

  static const login = '/login';
  static const register = '/register';
  static const registerClient = '/register/client';
  static const registerTenant = '/register/tenant';
  static const registerOwner = '/register/owner';
  static const forgotPassword = '/forgot-password';

  static const home = '/home';
  static const explore = '/explore';
  static const profile = '/profile';
  static const editProfile = '/profile/edit';
  static const changePassword = '/profile/change-password';
  static const preferences = '/profile/preferences';
  static const notifications = '/notifications';

  static const categoryList = '/categories';
  static const search = '/search';
  static const listingList = '/listings';
  static const listingDetail = '/listings/detail';
  static const listingFavorites = '/listings/favorites';
  static const listingReviews = '/listings/reviews';
  static const owners = '/proprietaires';
  static const ownerDetail = '/proprietaires/detail';
  static const visits = '/visits';
  static const ownerVisits = '/owner/visits';
  static const visitDetail = '/visits/detail';

  static const conversations = '/messages';
  static const conversationChat = '/messages/conversation';
  static const conversationEmail = '/messages/email';

  static const support = '/support';
  static const faq = '/faq';
  static const contactUs = '/contact-us';
  static const myTickets = '/support/my-tickets';
  static const ticketDetail = '/support/ticket-detail';
  static const termsConditions = '/terms-conditions';
  static const privacyPolicy = '/privacy-policy';
  static const about = '/about';

  static const adminDashboard = '/admin/dashboard';
  static const adminListingDetail = '/admin/listings/detail';
  static const adminRealEstateReports = '/admin/reports/properties';
  static const adminListings = '/admin/listings';
  static const adminListingReports = '/admin/listing-reports';
  static const adminSupportInbox = '/admin/support';
  static const adminSupportDetail = '/admin/support/ticket';
  static const adminVisits = '/admin/visits';
  static const adminVisitDetail = '/admin/visits/detail';
  static const adminVisitDisputes = '/admin/visits/disputes';
  static const adminVisitDisputeDetail = '/admin/visits/disputes/detail';
  static const adminListingReviews = '/admin/listing-reviews';
  static const adminListingReviewReports = '/admin/listing-review-reports';
  static const adminListingReviewDetail = '/admin/listing-reviews/detail';
  static const adminOwnerVerifications = '/admin/owner-verifications';
  static const adminOwnerVerificationDetail =
      '/admin/owner-verifications/detail';
  static const adminNotifications = '/admin/notifications';
  static const adminNotificationCampaigns = '/admin/notifications/campaigns';
  static const adminAudit = '/admin/audit';
  static const adminLegal = '/admin/legal';
  static const adminFaq = '/admin/faq';
  static const adminUsers = '/admin/users';
  static const adminUserDetail = '/admin/users/detail';
  static const adminUserCreate = '/admin/users/create';
  static const adminAccess = '/admin/access';
  static const adminBanners = '/admin/banners';
  static const adminBannerForm = '/admin/banners/form';
  static const adminSettings = '/admin/settings';
  static const adminBackups = '/admin/backups';

  static const ownerDashboard = '/owner/dashboard';
  static const ownerReviews = '/owner/reviews';
  static const ownerReviewDetail = '/owner/reviews/detail';
  static const myListings = '/owner/listings';
  static const listingForm = '/owner/listings/form';
}
