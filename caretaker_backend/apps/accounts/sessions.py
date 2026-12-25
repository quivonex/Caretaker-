"""Signing out: refresh tokens that stop working after a password change
or a logout.

SIMPLE_JWT["CHECK_REVOKE_TOKEN"] puts a fingerprint of the password in
every token and refuses access tokens after the password has changed.
The library does not check it when a token is refreshed; that is done here."""
from django.contrib.auth import get_user_model
from rest_framework.exceptions import AuthenticationFailed
from rest_framework_simplejwt.serializers import TokenRefreshSerializer
from rest_framework_simplejwt.settings import api_settings
from rest_framework_simplejwt.tokens import RefreshToken
from rest_framework_simplejwt.utils import get_md5_hash_password
from rest_framework_simplejwt.views import TokenRefreshView


def new_tokens(user):
    refresh = RefreshToken.for_user(user)
    return {"refresh": str(refresh), "access": str(refresh.access_token)}


class SessionRefreshSerializer(TokenRefreshSerializer):
    def validate(self, attrs):
        token = self.token_class(attrs["refresh"])
        user = get_user_model().objects.filter(
            id=token.payload.get(api_settings.USER_ID_CLAIM)).first()
        if user is None or (
            token.payload.get(api_settings.REVOKE_TOKEN_CLAIM)
            != get_md5_hash_password(user.password)
        ):
            raise AuthenticationFailed(
                "Your session has ended. Please sign in again.", "session_ended")
        return super().validate(attrs)


class SessionRefreshView(TokenRefreshView):
    serializer_class = SessionRefreshSerializer
