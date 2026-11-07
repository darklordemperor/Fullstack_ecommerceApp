export interface UserModel {
  readonly id: string;
  readonly name: string;
  readonly lastname: string;
  readonly age: number;
  readonly gender?: string;
  readonly email: string;
  readonly role: string[];
  readonly banned: boolean;
  readonly address?: string;
  readonly profile_image?: string;
  readonly shop_name?: string;
  readonly shop_location?: string;
  readonly tax_payer_number?: string;
  readonly seller_status?: string;
}
