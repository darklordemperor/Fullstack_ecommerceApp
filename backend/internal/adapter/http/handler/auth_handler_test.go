package handler

import (
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestValidateRegisterAcceptsValidCustomer(t *testing.T) {
	req := model.RegisterRequest{
		Name:                 "Ada",
		Lastname:             "Lovelace",
		Age:                  28,
		Gender:               "Other",
		Email:                "ada@example.com",
		Address:              "Bangkok, Thailand",
		Password:             "abc12345",
		ConfirmPassword:      "abc12345",
		AcceptPrivacyPolicy:  true,
		PrivacyPolicyVersion: model.PrivacyPolicyVersion,
	}

	errs := validateRegister(req)
	if len(errs) != 0 {
		t.Fatalf("expected no validation errors, got %v", errs)
	}
}

func TestValidateRegisterReturnsFieldErrors(t *testing.T) {
	req := model.RegisterRequest{
		Name:            " ",
		Lastname:        "",
		Age:             17,
		Email:           "not-an-email",
		Password:        "onlyletters",
		ConfirmPassword: "abc12345",
	}

	errs := validateRegister(req)
	for _, field := range []string{"name", "lastname", "age", "email", "password", "confirm_password", "accept_privacy_policy"} {
		if _, ok := errs[field]; !ok {
			t.Fatalf("expected validation error for %s, got %v", field, errs)
		}
	}
}

func TestValidateRegisterAcceptsMixedCaseAndSymbolPasswords(t *testing.T) {
	req := model.RegisterRequest{
		Name:                 "Ada",
		Lastname:             "Lovelace",
		Age:                  28,
		Gender:               "Other",
		Email:                "ada@example.com",
		Address:              "Bangkok, Thailand",
		Password:             "Str0ng-Pass!",
		ConfirmPassword:      "Str0ng-Pass!",
		AcceptPrivacyPolicy:  true,
		PrivacyPolicyVersion: model.PrivacyPolicyVersion,
	}

	if errs := validateRegister(req); len(errs) != 0 {
		t.Fatalf("expected mixed-case password with symbols to pass, got %v", errs)
	}
}

func TestValidateRegisterRequiresConfirmPassword(t *testing.T) {
	req := model.RegisterRequest{
		Name:     "Grace",
		Lastname: "Hopper",
		Age:      30,
		Email:    "grace@example.com",
		Password: "abc12345",
	}

	errs := validateRegister(req)
	if got := errs["confirm_password"]; got != "confirm password is required" {
		t.Fatalf("expected confirm password required error, got %q from %v", got, errs)
	}
}

func TestValidateRegisterRejectsAnOutdatedPrivacyPolicy(t *testing.T) {
	req := model.RegisterRequest{
		Name: "Ada", Lastname: "Lovelace", Age: 28, Gender: "Other",
		Email: "ada@example.com", Address: "Bangkok",
		Password: "abc12345", ConfirmPassword: "abc12345",
		AcceptPrivacyPolicy: true, PrivacyPolicyVersion: "2020-01-01",
	}

	errs := validateRegister(req)
	if _, ok := errs["privacy_policy_version"]; !ok || len(errs) != 1 {
		t.Fatalf("expected only a privacy_policy_version error, got %v", errs)
	}
}
