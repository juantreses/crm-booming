<?php

namespace Espo\Modules\LeadManager\Validators;

use Espo\Core\Exceptions\BadRequest;

interface LeadDataValidator
{
    /**
     * @throws BadRequest
     */
    public function validate(\StdClass $data): void;
}
