import { Body, Controller, Delete, Get, Param, Post, Put, UseGuards } from '@nestjs/common';
import { JwtAuthGuard } from '../common/guards/jwt-auth.guard';
import { RolesGuard } from '../common/guards/roles.guard';
import { Roles } from '../common/decorators/roles.decorator';
import { UsersService } from './users.service';
import { CreateStaffUserDto } from './dto/create-staff-user.dto';
import { UpdateStaffUserDto } from './dto/update-staff-user.dto';

@UseGuards(JwtAuthGuard, RolesGuard)
@Roles('admin')
@Controller('users')
export class UsersController {
  constructor(private readonly usersService: UsersService) {}

  @Get()
  listStaff() {
    return this.usersService.listStaff();
  }

  @Post()
  createStaffUser(@Body() dto: CreateStaffUserDto) {
    return this.usersService.createStaffUser(dto);
  }

  @Put(':id')
  updateStaffUser(@Param('id') id: string, @Body() dto: UpdateStaffUserDto) {
    return this.usersService.updateStaffUser(id, dto);
  }

  @Delete(':id')
  deactivateStaffUser(@Param('id') id: string) {
    return this.usersService.deactivateStaffUser(id);
  }

  @Post(':id/reactivate')
  reactivateStaffUser(@Param('id') id: string) {
    return this.usersService.reactivateStaffUser(id);
  }
}
