import 'package:flutter_test/flutter_test.dart';
import 'package:manufex/subscription/account_profile.dart';

void main() {
  test('Google profile keeps the name and an https photo', () {
    expect(
      googleProfileName({'full_name': ' Ada Pabrik ', 'name': 'Ada'}),
      'Ada Pabrik',
    );
    expect(
      googleProfileAvatar({
        'picture': 'https://lh3.googleusercontent.com/a/ada',
      }),
      'https://lh3.googleusercontent.com/a/ada',
    );
    expect(googleProfileAvatar({'picture': 'javascript:alert(1)'}), isNull);
  });

  test('company and payment drafts reject incomplete B2B details', () {
    expect(
      companyDraftError(
        const CompanyDraft(
          legalName: 'PT Ada',
          entityType: 'pt',
          npwp: '123',
          nib: '1234567890123',
          address: 'Jl. Industri No. 8',
          city: 'Semarang',
          province: 'Jawa Tengah',
          postalCode: '50123',
          companyPhone: '0241234567',
          billingEmail: 'billing@pabrik.test',
          contactName: 'Ada',
          contactTitle: 'Direktur',
          contactPhone: '08123456789',
        ),
      ),
      'NPWP harus 15 atau 16 digit.',
    );

    expect(
      companyDraftError(
        const CompanyDraft(
          legalName: 'PT Ada',
          entityType: 'pt',
          npwp: '',
          nib: '',
          address: 'Jl. Industri No. 8',
          city: 'Semarang',
          province: 'Jawa Tengah',
          postalCode: '50123',
          companyPhone: '0241234567',
          billingEmail: 'billing@pabrik.test',
          contactName: 'Ada',
          contactTitle: 'Direktur',
          contactPhone: '08123456789',
        ),
      ),
      isNull,
    );

    final company = normalizeCompany(
      const CompanyDraft(
        legalName: 'PT Ada',
        entityType: 'pt',
        npwp: '01.234.567.8-901.000',
        nib: '1234 5678 90123',
        address: 'Jl. Industri No. 8',
        city: 'Semarang',
        province: 'Jawa Tengah',
        postalCode: '50.123',
        companyPhone: '(024) 1234567',
        billingEmail: 'billing@pabrik.test',
        contactName: 'Ada',
        contactTitle: 'Direktur',
        contactPhone: '0812-3456-789',
      ),
    );
    expect(companyDraftError(company), isNull);
    expect(company.npwp, '012345678901000');
    expect(company.nib, '1234567890123');

    expect(
      paymentDraftError(const PaymentDraft.invoice(invoiceTermDays: 7)),
      'Pilih jangka waktu tagihan.',
    );
    expect(
      paymentDraftError(
        const PaymentDraft.card(
          cardBrand: 'visa',
          cardLastFour: '12',
          cardholderName: 'Ada',
        ),
      ),
      'Isi 4 digit terakhir kartu.',
    );
    final bank = normalizePayment(
      const PaymentDraft.bank(
        bankName: 'BCA',
        accountHolder: 'PT Ada',
        accountNumber: '123-456-7890',
      ),
    );
    expect(paymentDraftError(bank), isNull);
    expect(bank.accountNumber, '1234567890');
  });

  test('portal accounts expose the owner role status', () {
    expect(
      const AccountRecord(id: 'account-1', email: 'ada@pabrik.test').role,
      'owner',
    );
    expect(
      const AccountRecord(id: 'account-1', email: 'ada@pabrik.test').roleLabel,
      'Pemilik',
    );
    expect(
      AccountRecord.fromRow({
        'id': 'account-1',
        'email': 'ada@pabrik.test',
        'role': 'owner',
      }).roleLabel,
      'Pemilik',
    );
  });

  test('a saved account keeps only the last four digits of a secret', () {
    final stored =
        const AccountRecord(
          id: 'account-1',
          email: 'ada@pabrik.test',
        ).withCompany(
          const CompanyDraft(
            legalName: 'PT Ada',
            entityType: 'pt',
            npwp: '012345678901000',
            nib: '1234567890123',
            address: 'Jl. Industri No. 8',
            city: 'Semarang',
            province: 'Jawa Tengah',
            postalCode: '50123',
            companyPhone: '0241234567',
            billingEmail: 'billing@pabrik.test',
            contactName: 'Ada',
            contactTitle: 'Direktur',
            contactPhone: '08123456789',
          ),
        );
    expect(stored.npwpHint, '1000');
    expect(stored.nibHint, '0123');
    expect(stored.companyPhoneHint, '4567');
    expect(stored.contactPhoneHint, '6789');

    final loaded = AccountRecord.fromRow({
      'id': 'account-1',
      'email': 'ada@pabrik.test',
      'npwp': '012345678901000',
      'account_number': '1234567890',
      'npwp_hint': '1000',
      'account_number_hint': '7890',
      'npwp_hint_bad': '012345678901000',
    });
    expect(loaded.npwpHint, '1000');
    expect(loaded.accountNumberHint, '7890');
    expect(
      AccountRecord.fromRow({
        'id': 'account-1',
        'email': 'ada@pabrik.test',
        'npwp_hint': '012345678901000',
      }).npwpHint,
      isNull,
    );
  });
}
