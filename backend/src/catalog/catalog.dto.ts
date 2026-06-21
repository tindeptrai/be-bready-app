import { IsArray, IsNumber, IsOptional, IsString, IsUUID, Min, ValidateNested } from 'class-validator';
import { Type } from 'class-transformer';

export class CreateCourseDto {
  @IsOptional() @IsUUID('all') id?: string;
  @IsString() name: string;
  @IsOptional() @IsString() description?: string;
}

export class UpdateCourseDto {
  @IsOptional() @IsString() name?: string;
  @IsOptional() @IsString() description?: string;
}

export class CreateDeckDto {
  @IsOptional() @IsUUID('all') id?: string;
  @IsString() name: string;
  @IsOptional() @IsString() description?: string;
  @IsOptional() @IsString() category?: string;
  @IsOptional() @IsUUID('all') courseId?: string;
}

export class UpdateDeckDto {
  @IsOptional() @IsString() name?: string;
  @IsOptional() @IsString() description?: string;
  @IsOptional() @IsString() category?: string;
}

export class CreateCardDto {
  @IsOptional() @IsUUID('all') id?: string;
  @IsUUID('all') deckId: string;
  @IsString() front: string;
  @IsString() back: string;
  @IsOptional() @IsString() example?: string;
  @IsOptional() @IsNumber() @Min(0) position?: number;
}

export class CreateCardsBulkDto {
  @IsArray()
  @ValidateNested({ each: true })
  @Type(() => CreateCardDto)
  cards: CreateCardDto[];
}

export class UpdateCardDto {
  @IsOptional() @IsString() front?: string;
  @IsOptional() @IsString() back?: string;
  @IsOptional() @IsString() example?: string;
  @IsOptional() @IsNumber() @Min(0) position?: number;
}
