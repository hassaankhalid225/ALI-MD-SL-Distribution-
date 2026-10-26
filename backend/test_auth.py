import unittest
from fastapi.testclient import TestClient
from app.main import app

class TestAuthAPI(unittest.TestCase):
    def setUp(self):
        self.client = TestClient(app)

    def test_login_success(self):
        response = self.client.post("/api/v1/auth/login", json={
            "email": "ali-md@system.com",
            "password": "ali123456"
        })
        self.assertEqual(response.status_code, 200)
        data = response.json()
        self.assertIn("access_token", data)
        self.assertEqual(data["token_type"], "bearer")
        self.assertEqual(data["user"]["email"], "ali-md@system.com")
        self.assertEqual(data["user"]["role"], "admin")

    def test_login_failure_wrong_password(self):
        response = self.client.post("/api/v1/auth/login", json={
            "email": "ali-md@system.com",
            "password": "wrong_password"
        })
        self.assertEqual(response.status_code, 401)
        data = response.json()
        self.assertIn("detail", data)

    def test_current_user_me(self):
        login_res = self.client.post("/api/v1/auth/login", json={
            "email": "ali-md@system.com",
            "password": "ali123456"
        })
        token = login_res.json()["access_token"]
        
        me_res = self.client.get("/api/v1/auth/me", headers={
            "Authorization": f"Bearer {token}"
        })
        self.assertEqual(me_res.status_code, 200)
        user_data = me_res.json()
        self.assertEqual(user_data["email"], "ali-md@system.com")

    def test_current_user_unauthorized(self):
        response = self.client.get("/api/v1/auth/me")
        self.assertEqual(response.status_code, 401)

    def test_unauthenticated_requests_denied(self):
        endpoints = [
            "/api/v1/products/",
            "/api/v1/categories/",
            "/api/v1/clients/",
            "/api/v1/invoices/",
            "/api/v1/settings/",
        ]
        for ep in endpoints:
            res = self.client.get(ep)
            self.assertEqual(
                res.status_code,
                401,
                f"Endpoint {ep} should be protected but returned {res.status_code}",
            )

    def test_authenticated_requests_succeed(self):
        login_res = self.client.post("/api/v1/auth/login", json={
            "email": "ali-md@system.com",
            "password": "ali123456"
        })
        token = login_res.json()["access_token"]
        headers = {"Authorization": f"Bearer {token}"}

        endpoints = [
            "/api/v1/products/",
            "/api/v1/categories/",
            "/api/v1/clients/",
            "/api/v1/invoices/",
            "/api/v1/settings/",
        ]
        for ep in endpoints:
            res = self.client.get(ep, headers=headers)
            self.assertEqual(
                res.status_code,
                200,
                f"Endpoint {ep} failed with status {res.status_code} for authenticated user",
            )

if __name__ == "__main__":
    unittest.main()

