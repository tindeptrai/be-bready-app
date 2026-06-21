import { IsString, MinLength, IsOptional, Matches } from 'class-validator';

export class RegisterDto {
  @IsString()
  @MinLength(2)
  name: string;

  @IsString()
  @MinLength(3)
  @Matches(/^[a-zA-Z0-9_.]+$/, {
    message: 'Username chỉ gồm chữ, số, dấu _ hoặc .',
  })
  username: string;

  @IsString()
  @MinLength(6)
  password: string;

  @IsOptional()
  @IsString()
  timezone?: string;
}

export class LoginDto {
  @IsString()
  username: string;

  @IsString()
  password: string;
}
